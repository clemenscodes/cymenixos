{ cymenixos, ... }:
let
  inherit (cymenixos) adapter contribution ports;
in
adapter {
  port = ports.system.hardware.model;
  name = "libreboot_board";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs {
        modules.demand = [
          "xhci_pci"
          "usb_storage"
          "uas"
          "sd_mod"
          "ahci"
          "i8042"
          "atkbd"
        ];
      })
    ];
  };
}
