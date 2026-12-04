{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    attrNames
    filter
    head
    ;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  sops = cymenixos.tree.nodes."flavors/applications/secrets".adapters.sops;
  identities.decryption = ".config/sops/age/keys.txt";
  sops_settings = {
    encrypted_file = "/home/alice/secrets.yaml";
    inherit identities;
  };
  secrets_instance =
    {
      secrets ? { },
      adapter_settings ? { },
      alice ? { },
      user ? "alice",
    }:
    fixture.instance {
      applications.secrets = {
        adapter = "sops";
        adapters.sops = sops_settings // adapter_settings;
      }
      // secrets;
      key = "secrets";
      inherit alice user;
    };
  default_instance = secrets_instance { };
  mail = secrets_instance { secrets.names = [ "mail/password" ]; };
  steps =
    role_instance:
    contribution.values [ "activation" "steps" ] role_instance.contributions;
  step_summary = step: { inherit (step) name predecessors; };
  step_summaries = role_instance: map step_summary (steps role_instance);
  step_name = step: step.name;
  step_names = role_instance: map step_name (steps role_instance);
  named_step =
    role_instance: name:
    let
      name_presence = step: step.name == name;
    in
    head (filter name_presence (steps role_instance));
  argument_text = argument: argument.text;
  argument_texts = step: map argument_text step.invocation.arguments;
  mail_step = named_step mail "secret_mail_password";
  settings_errors =
    value:
    let
      stated_errors = type.errors {
        type = sops.settings;
        inherit value;
      };
      variant = stated_error: stated_error.variant;
    in
    map variant stated_errors;
  filled_settings = filling {
    type = sops.settings;
    value = sops_settings;
  };
  relocation = secrets_instance {
    adapter_settings.directory = ".local/secrets";
  };
  ssh_key = secrets_instance {
    secrets.names = [ "mail/password" ];
    adapter_settings.identities = identities // {
      remote_shell = ".ssh/id_ed25519";
    };
  };
  machine_key = secrets_instance {
    secrets.names = [ "mail/password" ];
    adapter_settings.identities.decryption = "/persist/keys/age.txt";
  };
in
[
  {
    name = "a machine whose secrets of a person are sops assembles";
    outcome = map cymenixos.error.description default_instance.errors;
    expectation = [ ];
  }
  {
    name = "sops places no file of a secret in the home";
    outcome = contribution.values [ "files" ] default_instance.contributions;
    expectation = [ ];
  }
  {
    name = "the machine keeps the directories of sops across starts";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] default_instance.contributions;
    expectation = [
      ".config/sops"
      ".config/sops-nix"
    ];
  }
  {
    name = "sops decrypts into the directory of its secrets by default";
    outcome = filled_settings.directory;
    expectation = ".config/sops-nix/secrets";
  }
  {
    name = "sops without its encrypted file misses a field";
    outcome = settings_errors { inherit identities; };
    expectation = [ "field_absence" ];
  }
  {
    name = "sops without the identity of the decryption misses a field";
    outcome = settings_errors (sops_settings // { identities = { }; });
    expectation = [ "field_absence" ];
  }
  {
    name = "sops without a secret generates the key of age alone";
    outcome = step_summaries default_instance;
    expectation = [
      {
        name = "age_key";
        predecessors = [ ];
      }
    ];
  }
  {
    name = "sops decrypts a secret after the generation of the key";
    outcome = step_summaries mail;
    expectation = [
      {
        name = "age_key";
        predecessors = [ ];
      }
      {
        name = "secret_directory";
        predecessors = [ ];
      }
      {
        name = "secret_mail_password";
        predecessors = [
          "age_key"
          "secret_directory"
        ];
      }
    ];
  }
  {
    name = "sops makes the directory of the secrets a directory before the first secret";
    outcome = argument_texts (named_step mail "secret_directory");
    expectation = [ "/home/alice/.config/sops-nix/secrets" ];
  }
  {
    name = "sops generates the key of age in the home of its user";
    outcome = argument_texts (named_step mail "age_key");
    expectation = [ "/home/alice/.config/sops/age/keys.txt" ];
  }
  {
    name = "a step of sops extracts the secret by the segments of its name";
    outcome = argument_texts mail_step;
    expectation = [
      "/home/alice/secrets.yaml"
      "[\"mail\"][\"password\"]"
      "/home/alice/.config/sops-nix/secrets/mail/password"
    ];
  }
  {
    name = "a step of sops reads the key of age from the home of its user";
    outcome = mail_step.invocation.environment;
    expectation.SOPS_AGE_KEY_FILE = "/home/alice/.config/sops/age/keys.txt";
  }
  {
    name = "an absolute path of the key of age stays as it is, outside the home";
    outcome = {
      generation = argument_texts (named_step machine_key "age_key");
      decryption =
        (named_step machine_key "secret_mail_password").invocation.environment;
    };
    expectation = {
      generation = [ "/persist/keys/age.txt" ];
      decryption.SOPS_AGE_KEY_FILE = "/persist/keys/age.txt";
    };
  }
  {
    name = "the identity of the remote shell adds its file to the environment of the decryption";
    outcome = attrNames (named_step ssh_key "secret_mail_password")
      .invocation.environment;
    expectation = [
      "SOPS_AGE_KEY_FILE"
      "SOPS_AGE_SSH_PRIVATE_KEY_FILE"
    ];
  }
  {
    name = "a point, a dash or a slash in the name of a secret becomes an underscore";
    outcome = step_names (secrets_instance {
      secrets.names = [ "ssh/id-ed25519.key" ];
    });
    expectation = [
      "age_key"
      "secret_directory"
      "secret_ssh_id_ed25519_key"
    ];
  }
  {
    name = "a secret alice names is decrypted for alice and never for bob";
    outcome =
      let
        alice.applications.secrets.names = [ "mail/password" ];
      in
      {
        alice = step_names (secrets_instance {
          inherit alice;
        });
        bob = step_names (secrets_instance {
          inherit alice;
          user = "bob";
        });
      };
    expectation = {
      alice = [
        "age_key"
        "secret_directory"
        "secret_mail_password"
      ];
      bob = [ "age_key" ];
    };
  }
  {
    name = "the interface of sops names the directory of the decrypted secrets";
    outcome = relocation.interface;
    expectation.directory = ".local/secrets";
  }
]
