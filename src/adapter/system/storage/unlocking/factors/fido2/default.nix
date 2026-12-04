{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos)
    adapter
    cost
    error
    ports
    structure
    type
    ;
  salt_pattern = "[A-Za-z0-9+/]{43}=";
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
  };
  implementation = { settings, ... }: {
    errors =
      if match salt_pattern settings.salt == null then
        [ (salt_error settings.salt) ]
      else
        [ ];
    interface.key = {
      origin = "card";
      path = null;
      inherit (settings) relying_party salt;
    };
  };
}
