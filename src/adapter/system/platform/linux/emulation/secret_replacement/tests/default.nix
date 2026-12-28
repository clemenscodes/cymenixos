{ platform }:
let
  inherit (builtins) attrNames sort;
  inherit (platform.emulation) secret_replacement console_flavor system;
  configuration = adapter: source: {
    system = system // {
      users = {
        adapter = "account_database";
        accounts.alice = { };
        adapters.account_database.accounts.alice.password = source;
      };
    };
    flavors = {
      default_flavor = "console";
      console = console_flavor // {
        security = console_flavor.security // {
          secrets = {
            adapter = [ adapter ];
            adapters.${adapter}.decryption.identity_file = "/etc/cymenixos/identities";
          };
        };
        network.remote.shell = {
          adapter = "openssh";
          host_key.file = "/persist/etc/ssh/ssh_host_ed25519_key";
          adapters.openssh.private_host_key = source;
        };
      };
    };
    preferences.alice.applications.development.version_control.forges = {
      adapter = [ "gh" ];
      adapters.gh.token = source;
    };
  };
  age_replacement = secret_replacement {
    configuration = configuration "age" ./secret.age;
  };
  sops_replacement = secret_replacement {
    configuration = configuration "sops" ./secrets.yaml;
  };
  published_path = record: record.path;
  published_paths =
    replaced: sort (a: b: a < b) (map published_path replaced.secrets.published);
  owner_record = record: { inherit (record) path owner; };
  adapter_replacement =
    replaced: adapter:
    replaced.configuration.flavors.console.security.secrets.adapters.${adapter}.replacement;
  published_owners =
    replaced:
    sort (a: b: a.path < b.path) (map owner_record replaced.secrets.published);
in
[
  {
    name = "a replacement writes a test value for every secret of the machine and of an account";
    outcome = published_paths age_replacement;
    expectation = [
      "/run/secrets/accounts/alice/password"
      "/run/secrets/home/alice/gh/token"
    ];
  }
  {
    name = "a secret of an account is owned by its account and one of the machine by root";
    outcome = published_owners age_replacement;
    expectation = [
      {
        path = "/run/secrets/accounts/alice/password";
        owner = "root";
      }
      {
        path = "/run/secrets/home/alice/gh/token";
        owner = "alice";
      }
    ];
  }
  {
    name = "a provision such as the host key is provided at its path and written nowhere";
    outcome = age_replacement.secrets.provided;
    expectation = [
      {
        path = "/persist/etc/ssh/ssh_host_ed25519_key";
        mode = "400";
      }
    ];
  }
  {
    name = "the replacement of age names the test identity and the directory of the test values";
    outcome = attrNames (adapter_replacement age_replacement "age");
    expectation = [
      "directory"
      "identity_file"
    ];
  }
  {
    name = "the replacement of sops names the test identity and the document of the test values";
    outcome = attrNames (adapter_replacement sops_replacement "sops");
    expectation = [
      "document"
      "identity_file"
    ];
  }
  {
    name = "a replacement of sops writes the same secrets as one of age";
    outcome = published_paths sops_replacement;
    expectation = published_paths age_replacement;
  }
  {
    name =
      "the replacement applies the same test values to a related configuration, "
      + "every flavor with secrets alike, and leaves a flavor without secrets alone";
    outcome =
      let
        stated = configuration "age" ./secret.age;
        related = stated // {
          flavors = stated.flavors // {
            gaming = stated.flavors.console;
            plain = console_flavor // {
              security = removeAttrs console_flavor.security [ "secrets" ];
            };
          };
        };
        replaced = age_replacement.replacement related;
        gaming_replacement =
          replaced.flavors.gaming.security.secrets.adapters.age.replacement;
      in
      {
        same = gaming_replacement == adapter_replacement age_replacement "age";
        plain = replaced.flavors.plain.security.secrets.adapters or { };
      };
    expectation = {
      same = true;
      plain = { };
    };
  }
]
