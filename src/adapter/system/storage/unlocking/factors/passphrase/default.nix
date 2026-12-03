{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "passphrase";
  implementation = _: {
    interface.key = {
      origin = "console";
      path = null;
    };
  };
}
