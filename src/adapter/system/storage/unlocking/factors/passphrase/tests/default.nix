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
  outcome = passphrase.implementation { };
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
    name = "a passphrase has no settings";
    outcome = passphrase.settings.fields;
    expectation = { };
  }
  {
    name = "the key of a passphrase comes from the console and has no path";
    outcome = outcome.interface;
    expectation.key = {
      origin = "console";
      path = null;
    };
  }
  {
    name = "a passphrase contributes nothing";
    outcome = outcome.contributions or [ ];
    expectation = [ ];
  }
]
