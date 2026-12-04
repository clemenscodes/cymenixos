{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    ports
    structure
    type
    ;
in
adapter {
  port = ports.system.hardware.model;
  name = "padded_board";
  receivers = [ ports.flavors.startup.initramfs ];
  settings = structure "padded_board" {
    padding = structure.field type.text { };
  };
  implementation =
    { settings, ... }:
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs {
          contents = [ settings.padding ];
        })
      ];
    };
}
