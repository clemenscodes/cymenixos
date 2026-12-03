{ cymenixos, ... }:
let
  inherit (builtins) storeDir substring stringLength;
  inherit (cymenixos)
    adapter
    contribution
    cost
    error
    ports
    structure
    type
    ;
  store_prefix = "${storeDir}/";
  store_presence =
    source: substring 0 (stringLength store_prefix) source == store_prefix;
  store_error =
    source:
    error.mismatch.type {
      path = [ "source" ];
      expectation = "a file of the machine, never one of the store, which every account reads";
      finding = source;
    };
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "key_file";
  receivers = [ ports.system.startup.bootloader ];
  settings = structure "key_file" {
    path = structure.field type.text { cost = cost.reboot; };
    source = structure.field type.text { };
  };
  implementation = { settings, ... }: {
    errors =
      if store_presence settings.source then
        [ (store_error settings.source) ]
      else
        [ ];
    interface.key = {
      origin = "file";
      inherit (settings) path source;
    };
    contributions = [
      (contribution ports.system.startup.bootloader {
        early_files = [ { inherit (settings) path source; } ];
      })
    ];
  };
}
