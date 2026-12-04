{ cymenixos, ... }:
let
  ports.system.storage.unlocking.factors = {
    key = "system.storage.unlocking.factors.(factor)";
    dependencies = { };
  };
  fido2 = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  salt = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";
  outcome =
    stated_salt:
    fido2.implementation {
      settings = {
        relying_party = "cymenixos";
        salt = stated_salt;
      };
    };
in
[
  {
    name = "a card states its relying party and its salt as the key of a card";
    outcome = (outcome salt).interface.key;
    expectation = {
      origin = "card";
      path = null;
      relying_party = "cymenixos";
      inherit salt;
    };
  }
  {
    name = "a salt of other than 32 bytes in base64 is an error at its field";
    outcome = map cymenixos.error.description (outcome "c2FsdA==").errors;
    expectation = [
      "salt: expected 32 bytes in base64, found c2FsdA=="
    ];
  }
]
