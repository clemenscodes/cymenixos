{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    elemAt
    filter
    hashString
    head
    length
    match
    parseDrvName
    substring
    ;
  inherit (cymenixos) filling type;
  tokens.hardware_token.first_token.decryption_program = "/run/test_decryption";
  sops = cymenixos.tree.nodes."flavors/security/secrets".adapters.sops;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sops.settings;
        inherit value;
      }
    );
  stated_errors.decryption.hardware_tokens = true;
  filled = filling {
    type = sops.settings;
    value = stated_errors;
  };
  machine_secret = stated: {
    inherit (stated) name owner mode;
    source = "${./machine.yaml}";
    provision_path = null;
  };
  secret_offers = files: [ { value.secrets = map machine_secret files; } ];
  host_provision = {
    name = "identities/host";
    source = "${./host.yaml}";
    owner = "alice";
    mode = "0400";
    provision_path = "/persist/host_key";
  };
  provision_offers = [ { value.secrets = [ host_provision ]; } ];
  sealing = file: "secrets_${substring 0 16 (hashString "sha256" file)}";
  machine_sealing = sealing "${./machine.yaml}";
  account_sealing = sealing "${./account.yaml}";
  account_home.secrets = [
    {
      name = "mail/token";
      source = "${./account.yaml}";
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
  implementation =
    settings: preferences:
    sops.implementation {
      inherit settings;
      dependencies = {
        realizations.home = home_offers preferences;
        realizations.secrets = secret_offers [
          {
            name = "mail/password";
            owner = null;
            mode = "0400";
          }
          {
            name = "token";
            owner = "alice";
            mode = "0440";
          }
        ];
        inherit tokens;
      };
    };
  yielded_outcome = implementation filled { };
  root_work = head yielded_outcome.interface.realization.root;
  with_account =
    head
      (implementation filled {
        alice = [ account_home ];
      }).interface.realization.root;
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  argument_text = argument: argument.text;
  invocation_arguments = invocation: map argument_text invocation.arguments;
  publication = head root_work.phases.preparation;
  account_position = head with_account.phases.preparation;
  account_ownership = head with_account.phases.transition;
  invalid_outcome =
    files:
    map (stated_error: stated_error.finding or null) (
      (sops.implementation {
        settings = filled;
        dependencies = {
          realizations.home = [ ];
          realizations.secrets = secret_offers files;
          inherit tokens;
        };
      }).errors or [ ]
    );
  program_name = program: (parseDrvName (store_name "${program}")).name;
  provisioned_filled = filled;
  provisioned_root_work =
    identity:
    (head
      (sops.implementation {
        settings = provisioned_filled // {
          decryption = provisioned_filled.decryption // {
            identity_file = identity;
          };
        };
        dependencies = {
          realizations.home = [ ];
          realizations.secrets = provision_offers;
          inherit tokens;
        };
      }).interface.realization.root
    );
  sealed_offer.value.keyring_prefix = "cymenixos:sealed:";
  publication_prefix =
    sealed_keys:
    let
      root_work =
        head
          (sops.implementation {
            settings = provisioned_filled;
            dependencies = {
              realizations = {
                home = [ ];
                secrets = provision_offers;
                inherit sealed_keys;
              };
              inherit tokens;
            };
          }).interface.realization.root;
    in
    (head root_work.phases.preparation).environment.KEYRING_PREFIX;
  card_invocation = head (provisioned_root_work null).phases.provisioning;
  ownership_invocation = head (provisioned_root_work null).phases.transition;
  test_invocation = head (provisioned_root_work "/run/test_identity.txt")
    .phases.provisioning;
  test_publication = head (provisioned_root_work "/run/test_identity.txt")
    .phases.preparation;
in
[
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
    name = "sops writes no provision and names no file of identities by default";
    outcome = {
      identity_file = filled.decryption.identity_file;
      provisioning = root_work.phases.provisioning;
    };
    expectation = {
      identity_file = null;
      provisioning = [ ];
    };
  }
  {
    name = "a provision of sops is an invocation of the phase provisioning";
    outcome = {
      arguments = invocation_arguments card_invocation;
      program = program_name card_invocation.program;
    };
    expectation = {
      arguments = [
        "${./host.yaml}"
        "/persist/host_key"
        "0400"
      ];
      program = "provision_secret/bin/provision_secret";
    };
  }
  {
    name = "a provision of an account receives its owner at every activation";
    outcome = invocation_arguments ownership_invocation;
    expectation = [
      "alice"
      "/persist/host_key"
    ];
  }
  {
    name = "a provision and a publication decrypt through the program of the decryption alone";
    outcome = {
      card = attrNames card_invocation.environment;
      test = attrNames test_invocation.environment;
      publication = attrNames test_publication.environment;
    };
    expectation = {
      card = [ "DECRYPTION_PROGRAM" ];
      test = [ "DECRYPTION_PROGRAM" ];
      publication = [
        "DECRYPTION_PROGRAM"
        "KEYRING_PREFIX"
      ];
    };
  }
  {
    name = "sops conforms with its decryption alone, and names no key of the machine";
    outcome = {
      stated_errors = errors stated_errors;
      key = errors (stated_errors // { identities.decryption = "/var/lib/age.txt"; });
    };
    expectation = {
      stated_errors = [ ];
      key = [ "field_excess" ];
    };
  }
  {
    name = "sops states no source of its own, since every setting states its own";
    outcome = errors { encrypted_file = "${./machine.yaml}"; };
    expectation = [ "field_excess" ];
  }
  {
    name =
      "sops offers its realization in the channels root and probes, and nothing to the"
      + " initramfs";
    outcome = attrNames yielded_outcome.interface.realization;
    expectation = [
      "probes"
      "root"
    ];
  }
  {
    name = "one invocation of the preparation unseals every file and writes every secret";
    outcome = {
      arguments = invocation_arguments publication;
      program = program_name publication.program;
    };
    expectation = {
      arguments = [
        "--sealing"
        (elemAt (invocation_arguments publication) 1)
        machine_sealing
        "--secret"
        machine_sealing
        "mail/password"
        "mail/password"
        "0400"
        "--secret"
        machine_sealing
        "home/alice/token"
        "home/alice/token"
        "0440"
        "--private"
        "home/alice"
      ];
      program = "secret_opening/bin/secret_opening";
    };
  }
  {
    name = "a secret of an account receives its owner in the transition";
    outcome = map invocation_arguments root_work.phases.transition;
    expectation = [
      [
        "alice"
        "/run/secrets/home/alice/token"
        "/run/secrets/home/alice"
      ]
    ];
  }
  {
    name =
      "a secret of an account opens with the key of its own file in a directory of the account"
      + " ";
    outcome = {
      sealings = filter (argument: match "secrets_.*" argument != null) (
        invocation_arguments account_position
      );
      private = elemAt (invocation_arguments account_position) (
        length (invocation_arguments account_position) - 1
      );
      ownership = invocation_arguments account_ownership;
    };
    expectation = {
      sealings = [
        machine_sealing
        account_sealing
        machine_sealing
        machine_sealing
        account_sealing
      ];
      private = "home/alice";
      ownership = [
        "alice"
        "/run/secrets/home/alice/token"
        "/run/secrets/home/alice/mail/token"
        "/run/secrets/home/alice"
      ];
    };
  }
  {
    name = "a secret whose name leaves its directory, or two secrets at one path, are refused";
    outcome = {
      escape = invalid_outcome [
        {
          name = "../etc/shadow";
          owner = null;
          mode = "0400";
        }
      ];
      repetition_errors = invalid_outcome [
        {
          name = "token";
          owner = null;
          mode = "0400";
        }
        {
          name = "token";
          owner = null;
          mode = "0440";
        }
      ];
    };
    expectation = {
      escape = [ "../etc/shadow" ];
      repetition_errors = [ "two secrets at /run/secrets/token" ];
    };
  }
  {
    name = "a secret below another secret is refused";
    outcome = invalid_outcome [
      {
        name = "mail";
        owner = null;
        mode = "0400";
      }
      {
        name = "mail/password";
        owner = null;
        mode = "0400";
      }
    ];
    expectation = [ "/run/secrets/mail" ];
  }
  {
    name = "sops that states hardware tokens where no token of the flavor decrypts is refused";
    outcome = map (stated_error: stated_error.finding or null) (
      (sops.implementation {
        settings = filled;
        dependencies = {
          realizations.home = [ ];
          realizations.secrets = secret_offers [
            {
              name = "token";
              owner = null;
              mode = "0400";
            }
          ];
          tokens.hardware_token = { };
        };
      }).errors or [ ]
    );
    expectation = [ "none in tokens.hardware_token" ];
  }
  {
    name = "sops without hardware tokens and without a file of identities is refused";
    outcome = map (stated_error: stated_error.finding or null) (
      (sops.implementation {
        settings = filling {
          type = sops.settings;
          value = { };
        };
        dependencies = {
          realizations.home = [ ];
          realizations.secrets = secret_offers [
            {
              name = "token";
              owner = null;
              mode = "0400";
            }
          ];
          inherit tokens;
        };
      }).errors or [ ]
    );
    expectation = [ "neither" ];
  }
  {
    name = "sops depends on the hardware tokens alone and knows none of their adapters";
    outcome = {
      hardware_token = sops.dependencies.tokens.hardware_token.element.port.key;
      ports = attrNames sops.dependencies.tokens;
    };
    expectation = {
      hardware_token = "flavors.(flavor).security.tokens.hardware_token";
      ports = [ "hardware_token" ];
    };
  }
  {
    name = "sops offers the root the program sops, for the owner who edits a file";
    outcome = map program_name root_work.programs;
    expectation = [ "sops" ];
  }
  {
    name =
      "sops with the replacement of a check claims its test document alone "
      + "among the test values, which the evaluation never reads";
    outcome =
      let
        replaced = sops.implementation {
          settings = filling {
            type = sops.settings;
            value.replacement = {
              identity_file = "/check/identities";
              document = "/check/document.yaml";
            };
          };
        };
      in
      {
        document = replaced.interface.claim "/check/document.yaml";
        test_value = replaced.interface.claim "/check/encrypted/passphrase.age";
        claimed = replaced.interface.claim ./machine.yaml;
      };
    expectation = {
      document = true;
      test_value = false;
      claimed = true;
    };
  }
]
