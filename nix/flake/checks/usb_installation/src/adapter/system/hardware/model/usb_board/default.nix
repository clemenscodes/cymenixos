{ cymenixos, ... }:
let
  inherit (cymenixos) adapter contribution ports;
in
adapter {
  port = ports.system.hardware.model;
  name = "usb_board";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs {
        modules.demand = [
          "xhci_pci"
          "usb_storage"
          "uas"
          "sd_mod"
          "nvme"
          "i8042"
          "atkbd"
        ];
      })
    ];
  };
}
