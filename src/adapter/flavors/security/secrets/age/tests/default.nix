{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    filter
    length
    head
    match
    parseDrvName
    ;
  inherit (cymenixos) filling;
  age = cymenixos.tree.nodes."flavors/security/secrets".adapters.age;
  hardware_tokens.first_token.decryption_program = "/run/test_decryption";
  settings_filling =
    decryption:
    filling {
      type = age.settings;
      value = {
        inherit decryption;
      };
    };
  filled_settings = settings_filling { hardware_tokens = true; };
  machine_offer.value.secrets = [
    {
      name = "password";
      source = "${./password.age}";
      owner = null;
      mode = "0400";
      provision_path = null;
    }
  ];
  account_home.secrets = [
    {
      name = "mail/token";
      source = "${./token.age}";
      owner = "alice";
      mode = "0400";
      provision_path = null;
    }
  ];
  home_offers =
    preferences:
    let
      user_offers =
        user:
        map (value: {
          path = [ user ];
          entry_names = { inherit user; };
          inherit value;
        }) preferences.${user};
    in
    concatMap user_offers (attrNames preferences);
  age_outcome =
    settings: preferences: tokens:
    age.implementation {
      inherit settings;
      dependencies = {
        realizations.home = home_offers preferences;
        realizations.secrets = [ machine_offer ];
        tokens.hardware_token = tokens;
      };
    };
  implementation = age_outcome filled_settings;
  sealed_offer.value.keyring_prefix = "cymenixos:sealed:";
  publication_prefix =
    sealed_keys:
    let
      sealed_work =
        head
          (age.implementation {
            settings = filled_settings;
            dependencies = {
              realizations = {
                home = [ ];
                secrets = [ machine_offer ];
                inherit sealed_keys;
              };
              tokens.hardware_token = hardware_tokens;
            };
          }).interface.realization.root;
    in
    (head sealed_work.phases.preparation).environment.KEYRING_PREFIX;
  yielded_outcome = implementation { alice = [ account_home ]; } hardware_tokens;
  root_work = head yielded_outcome.interface.realization.root;
  publication = head root_work.phases.preparation;
  argument_text = argument: argument.text;
  arguments = map argument_text publication.arguments;
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  program_name = program: (parseDrvName (store_name "${program}")).name;
in
[
  {
    name =
      "two secrets of one source, as one key of several hosts, are both written, and no file "
      + "of age reaches the initramfs";
    outcome =
      let
        shared_key = {
          source = "${./token.age}";
          owner = "alice";
          mode = "0400";
          provision_path = null;
        };
        shared_home.secrets = [
          (shared_key // { name = "openssh/hosts/amaru/identity"; })
          (shared_key // { name = "openssh/hosts/nani/identity"; })
        ];
        provided = implementation { alice = [ shared_home ]; } hardware_tokens;
        provided_root = head provided.interface.realization.root;
        published_arguments = map argument_text (head provided_root.phases.preparation)
        .arguments;
      in
      {
        early = provided.interface.realization ? early;
        published = length (
          filter (argument: argument == "--secret") published_arguments
        );
      };
    expectation = {
      early = false;
      published = 3;
    };
  }
  {
    name =
      "a secret with a provision path is decrypted there once at the start, sealed for no "
      + "unlock and written nowhere else, and a secret of sops is left to another adapter";
    outcome =
      let
        provided = age.implementation {
          settings = filled_settings;
          dependencies = {
            realizations.secrets = [
              {
                value.secrets = [
                  {
                    name = "remote_shell/host_key";
                    source = "${./host_key.age}";
                    owner = null;
                    mode = "0400";
                    provision_path = "/persist/etc/ssh/ssh_host_ed25519_key";
                  }
                  {
                    name = "network/wifi";
                    source = "${./wifi.yaml}";
                    owner = null;
                    mode = "0400";
                    provision_path = null;
                  }
                ];
              }
            ];
            tokens.hardware_token = hardware_tokens;
          };
        };
        provided_root = head provided.interface.realization.root;
      in
      {
        provisioning = map (
          invocation: map argument_text invocation.arguments
        ) provided_root.phases.provisioning;
        publication = map argument_text (head provided_root.phases.preparation)
        .arguments;
      };
    expectation = {
      provisioning = [
        [
          "${./host_key.age}"
          "/persist/etc/ssh/ssh_host_ed25519_key"
          "0400"
        ]
      ];
      publication = [ ];
    };
  }
  {
    name =
      "the publication takes sealed keys under the prefix an unlocking offers, "
      + "and none without an unlocking that offers one";
    outcome = {
      unlocking = publication_prefix [ sealed_offer ];
      absence = publication_prefix [ ];
    };
    expectation = {
      unlocking = "cymenixos:sealed:";
      absence = "";
    };
  }
  {
    name = "one invocation of the preparation writes every secret from its own file of age";
    outcome = arguments;
    expectation = [
      "--secret"
      "${./password.age}"
      "password"
      "0400"
      "--secret"
      "${./token.age}"
      "home/alice/mail/token"
      "0400"
      "--private"
      "home/alice"
    ];
  }
  {
    name = "an account receives the ownership of its secrets in the transition";
    outcome = map (
      invocation: map argument_text invocation.arguments
    ) root_work.phases.transition;
    expectation = [
      [
        "alice"
        "/run/secrets/home/alice/mail/token"
        "/run/secrets/home/alice"
      ]
    ];
  }
  {
    name = "age without hardware tokens and without a file of identities is refused";
    outcome = map (stated_error: stated_error.finding or null) (
      (age_outcome (settings_filling { }) { } hardware_tokens).errors or [ ]
    );
    expectation = [ "neither" ];
  }
  {
    name = "age that states hardware tokens where no token of the flavor decrypts is refused";
    outcome = map (stated_error: stated_error.finding or null) (
      (implementation { } { }).errors or [ ]
    );
    expectation = [ "none in tokens.hardware_token" ];
  }
  {
    name = "age with a file of identities needs no hardware token";
    outcome =
      (age_outcome (settings_filling {
        identity_file = "/run/test_identity.txt";
      }) { } { }).errors;
    expectation = [ ];
  }
  {
    name = "age leaves a secret of an account in the format of sops to another adapter";
    outcome =
      (head
        (implementation {
          alice = [
            {
              secrets = [
                {
                  name = "mail/token";
                  source = "${./secrets.yaml}";
                  owner = "alice";
                  mode = "0400";
                  provision_path = null;
                }
              ];
            }
          ];
        } hardware_tokens).interface.realization.root
      ).phases.transition;
    expectation = [ ];
  }
  {
    name = "age offers the root the program age";
    outcome = map program_name root_work.programs;
    expectation = [ "age" ];
  }
  {
    name = "a secret whose name leaves its directory is refused";
    outcome = filter (finding: finding == "../shadow") (
      map (stated_error: stated_error.finding or null) (
        (age.implementation {
          settings = filled_settings;
          dependencies = {
            realizations.secrets = [
              {
                value.secrets = [
                  {
                    name = "../shadow";
                    source = "${./shadow.age}";
                    owner = null;
                    mode = "0400";
                    provision_path = null;
                  }
                ];
              }
            ];
            tokens.hardware_token = hardware_tokens;
          };
        }).errors or [ ]
      )
    );
    expectation = [ "../shadow" ];
  }
  {
    name = "a secret of an account that two settings offer alike is written once, without an error";
    outcome =
      let
        outcome = implementation {
          alice = [
            account_home
            account_home
          ];
        } hardware_tokens;
      in
      {
        errors = outcome.errors or [ ];
        arguments = length (
          filter (argument: argument == "home/alice/mail/token") (
            map argument_text (head (head outcome.interface.realization.root)
              .phases.preparation).arguments
          )
        );
      };
    expectation = {
      errors = [ ];
      arguments = 1;
    };
  }
  {
    name = "a secret of the machine an account owns below its home is private to that account";
    outcome =
      let
        keyring_offer.value.secrets = [
          {
            name = "home/alice/gnome_keyring/login_password";
            source = "${./login_password.age}";
            owner = "alice";
            mode = "0400";
            provision_path = null;
          }
        ];
        work = age.implementation {
          settings = filled_settings;
          dependencies = {
            realizations = {
              home = home_offers { alice = [ account_home ]; };
              secrets = [ keyring_offer ];
            };
            tokens.hardware_token = hardware_tokens;
          };
        };
        arguments = map argument_text (head (head work.interface.realization.root)
          .phases.preparation).arguments;
      in
      {
        errors = work.errors or [ ];
        private = length (filter (argument: argument == "--private") arguments);
      };
    expectation = {
      errors = [ ];
      private = 1;
    };
  }
  {
    name =
      "age without a secret to write offers no work and needs no decryption, "
      + "and its publication names where it writes secrets and what it claims";
    outcome =
      let
        empty = age.implementation {
          settings = settings_filling { };
          dependencies = {
            realizations = {
              home = [ ];
              secrets = [ ];
            };
            tokens.hardware_token = { };
          };
        };
      in
      {
        inherit (empty) errors;
        inherit (empty.interface) directory account_directory;
        claimed = empty.interface.claim ./password.age;
        unclaimed = empty.interface.claim ./wifi.yaml;
        root = empty.interface.realization.root;
      };
    expectation = {
      errors = [ ];
      directory = "/run/secrets";
      account_directory = "/run/secrets/home";
      root = [ ];
      claimed = true;
      unclaimed = false;
    };
  }
  {
    name =
      "a replacement of a check in the settings gives every secret its file below the"
      + " directory of the check, and tries no key of the unlocking, which no test value names";
    outcome =
      let
        replaced = age.implementation {
          settings = filling {
            type = age.settings;
            value = {
              decryption.hardware_tokens = true;
              replacement = {
                identity_file = "/check/identities";
                directory = "/check/secrets";
              };
            };
          };
          dependencies = {
            realizations = {
              home = home_offers { alice = [ account_home ]; };
              secrets = [ machine_offer ];
              sealed_keys = [ sealed_offer ];
            };
            tokens.hardware_token = { };
          };
        };
        replaced_root = head replaced.interface.realization.root;
        replaced_invocation = head replaced_root.phases.preparation;
        arguments = map argument_text replaced_invocation.arguments;
        file_presence = file: builtins.elem file arguments;
      in
      {
        inherit (replaced) errors;
        machine = file_presence "/check/secrets/password.age";
        account = file_presence "/check/secrets/home/alice/mail/token.age";
        keyring_prefix = replaced_invocation.environment.KEYRING_PREFIX;
      };
    expectation = {
      errors = [ ];
      machine = true;
      account = true;
      keyring_prefix = "";
    };
  }
  {
    name =
      "age with the replacement of a check claims a test value below its directory, "
      + "which the evaluation never reads";
    outcome =
      let
        replaced = age.implementation {
          settings = filling {
            type = age.settings;
            value.replacement = {
              identity_file = "/check/identities";
              directory = "/check/secrets";
            };
          };
        };
      in
      {
        test_value = replaced.interface.claim "/check/secrets/passphrase.age";
        claimed = replaced.interface.claim ./password.age;
        unclaimed = replaced.interface.claim ./wifi.yaml;
      };
    expectation = {
      test_value = true;
      claimed = true;
      unclaimed = false;
    };
  }
]
