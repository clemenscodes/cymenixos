{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
in
adapter {
  port = ports.system.hardware.model;
  name = "libreboot_board";
  kernel_interfaces = [ "linux" ];
  realizations = [ "early" ];
  implementation = _: {
    interface.realization.early = [
      {
        modules.demand = [
          "xhci_pci"
          "usb_storage"
          "uas"
          "sd_mod"
          "ahci"
          "i8042"
          "atkbd"
        ];
      }
    ];
  };
}
