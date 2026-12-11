{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    mapAttrs
    match
    ;
  inherit (cymenixos)
    adapter
    cost
    error
    ports
    structure
    type
    ;
  salt_pattern = "[A-Za-z0-9+/]{43}=";
  fingerprint_pattern = "[0-9a-f]{16}";
  card = structure "fido2 card" {
    fingerprint = structure.field type.text { cost = cost.activation; };
  };
  fingerprint_error =
    name: fingerprint:
    error.mismatch.type {
      path = [
        "cards"
        name
        "fingerprint"
      ];
      expectation = "16 hexadecimal digits in lowercase";
      finding = fingerprint;
    };
  salt_error =
    salt:
    error.mismatch.type {
      path = [ "salt" ];
      expectation = "32 bytes in base64";
      finding = salt;
    };
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "fido2";
  settings = structure "fido2" {
    relying_party = structure.field type.text {
      default = "cymenixos";
      cost = cost.installation;
    };
    salt = structure.field type.text { cost = cost.installation; };
    cards = structure.field (type.map card) {
      default = { };
      cost = cost.activation;
    };
  };
  implementation =
    { settings, ... }:
    let
      fingerprint = name: settings.cards.${name}.fingerprint;
      fingerprint_conformity =
        name: match fingerprint_pattern (fingerprint name) != null;
      deviant_names = filter (name: !(fingerprint_conformity name)) (
        attrNames settings.cards
      );
      salt_errors =
        if match salt_pattern settings.salt == null then
          [ (salt_error settings.salt) ]
        else
          [ ];
      fingerprint_errors = map (
        name: fingerprint_error name (fingerprint name)
      ) deviant_names;
    in
    {
      errors = salt_errors ++ fingerprint_errors;
      interface.key = {
        origin = "card";
        path = null;
        inherit (settings) relying_party salt;
        card_fingerprints = mapAttrs (_: card: card.fingerprint) settings.cards;
      };
    };
}
