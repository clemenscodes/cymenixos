{ cymenixos, ... }:
let
  passphrase =
    cymenixos.tree.nodes."system/storage/unlocking/factors".adapters.passphrase;
  publication = {
    directory = "/run/secrets";
    account_directory = "/run/secrets/home";
    claim = source: "${source}" == "${./passphrase.age}";
    decryption = "/nix/store/a-secrets/bin/card_decryption";
  };
  outcome = passphrase.implementation {
    settings.passphrase = null;
    dependencies.secrets."desktop.age" = publication;
  };
  stated_outcome =
    source:
    passphrase.implementation {
      settings.passphrase = source;
      dependencies.secrets = {
        "desktop.age" = publication;
        "gaming.age" = publication;
      };
    };
in
[
  {
    name = "a passphrase belongs to the factors and reaches no reader";
    outcome = {
      port = passphrase.port.key;
      inherit (passphrase) name realizations;
    };
    expectation = {
      port = "system.storage.unlocking.factors.(factor)";
      name = "passphrase";
      realizations = [ ];
    };
  }
  {
    name = "a passphrase states the secret of itself alone and needs the adapters of the secrets";
    outcome = {
      settings = builtins.attrNames passphrase.settings.fields;
      inherit (passphrase.dependencies.secrets) variant required;
    };
    expectation = {
      settings = [ "passphrase" ];
      variant = "map";
      required = true;
    };
  }
  {
    name = "the key of a passphrase comes from the console and has no path";
    outcome = outcome.interface;
    expectation.key = {
      origin = "console";
      path = null;
      source = null;
      secret_name = null;
      decryption = null;
    };
  }
  {
    name = "the secret of a passphrase is the source of its key, claimed in every flavor";
    outcome = {
      source = (stated_outcome ./passphrase.age).interface.key.source;
      inherit (stated_outcome ./passphrase.age) errors;
      unclaimed =
        map (stated_error: stated_error.path)
          (stated_outcome ./README.md).errors;
    };
    expectation = {
      source = ./passphrase.age;
      errors = [ ];
      unclaimed = [
        [
          "adapters"
          "passphrase"
          "passphrase"
        ]
      ];
    };
  }
  {
    name = "a passphrase offers nothing";
    outcome = outcome.interface.realization or { };
    expectation = { };
  }
  {
    name = "the key of a passphrase names its secret and the decryption of the claiming adapter";
    outcome = {
      inherit ((stated_outcome ./passphrase.age).interface.key)
        secret_name
        decryption
        ;
    };
    expectation = {
      secret_name = "unlocking/passphrase";
      decryption = "/nix/store/a-secrets/bin/card_decryption";
    };
  }
]
