{ cymenixos, ... }:
let
  ports.system.storage.unlocking.factors = {
    key = "system.storage.unlocking.factors.(factor)";
    dependencies = { };
  };
  passphrase = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  outcome = passphrase.implementation { settings.encrypted_file = null; };
  encrypted_outcome = passphrase.implementation {
    settings.encrypted_file = "/nix/store/a-passphrase.age";
  };
in
[
  {
    name = "a passphrase belongs to the factors and reaches no receiver";
    outcome = {
      port = passphrase.port.key;
      inherit (passphrase) name receivers;
    };
    expectation = {
      port = "system.storage.unlocking.factors.(factor)";
      name = "passphrase";
      receivers = [ ];
    };
  }
  {
    name = "a passphrase states the encrypted copy of itself alone";
    outcome = builtins.attrNames passphrase.settings.fields;
    expectation = [ "encrypted_file" ];
  }
  {
    name = "the key of a passphrase comes from the console and has no path";
    outcome = outcome.interface;
    expectation.key = {
      origin = "console";
      path = null;
      source = null;
    };
  }
  {
    name = "an encrypted copy of a passphrase is the source of its key";
    outcome = encrypted_outcome.interface.key.source;
    expectation = "/nix/store/a-passphrase.age";
  }
  {
    name = "a passphrase contributes nothing";
    outcome = outcome.contributions or [ ];
    expectation = [ ];
  }
]
