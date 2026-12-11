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
  named_outcome =
    cards: stated_salt:
    fido2.implementation {
      settings = {
        relying_party = "cymenixos";
        salt = stated_salt;
        inherit cards;
      };
    };
  outcome = named_outcome { };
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
      card_fingerprints = { };
    };
  }
  {
    name = "a card names the cards that answer it by their fingerprints";
    outcome =
      (named_outcome {
        matcha.fingerprint = "3f8e1c2a5b7d4e9f";
        sequwitie.fingerprint = "8a1b2c3d4e5f6a7b";
      } salt).interface.key.card_fingerprints;
    expectation = {
      matcha = "3f8e1c2a5b7d4e9f";
      sequwitie = "8a1b2c3d4e5f6a7b";
    };
  }
  {
    name = "a fingerprint other than 16 hexadecimal digits in lowercase is an error at its field";
    outcome =
      map cymenixos.error.description
        (named_outcome { matcha.fingerprint = "3F8E1C2A"; } salt).errors;
    expectation = [
      "cards.matcha.fingerprint: expected 16 hexadecimal digits in lowercase, found 3F8E1C2A"
    ];
  }
  {
    name = "a salt of other than 32 bytes in base64 is an error at its field";
    outcome = map cymenixos.error.description (outcome "c2FsdA==").errors;
    expectation = [
      "salt: expected 32 bytes in base64, found c2FsdA=="
    ];
  }
]
