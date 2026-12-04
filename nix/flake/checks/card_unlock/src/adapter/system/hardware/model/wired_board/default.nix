{ cymenixos, ... }:
let
  inherit (cymenixos) adapter contribution ports;
in
adapter {
  port = ports.system.hardware.model;
  name = "wired_board";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs {
        modules.demand = [ "e1000" ];
      })
    ];
  };
}
