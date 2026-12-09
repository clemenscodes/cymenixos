{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    cost
    ports
    structure
    type
    ;
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "passphrase";
  settings = structure "passphrase" {
    encrypted_file = structure.field (type.option type.text) {
      default = null;
      cost = cost.activation;
    };
  };
  implementation =
    { settings, ... }:
    {
      interface.key = {
        origin = "console";
        path = null;
        source = settings.encrypted_file;
      };
    };
}
