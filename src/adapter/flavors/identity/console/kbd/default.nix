{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    callPackage
    kbd
    lib
    writeText
    ;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  catalogs = type.enumeration [
    "kbd"
    "xkb"
  ];
  loadkeys = "${kbd}/bin/loadkeys";
  device_succession = {
    predecessors = [ "devices" ];
  };
  lock_service = {
    name = "vlock";
    session = null;
  };
in
adapter {
  port = ports.flavors.identity.console;
  name = "kbd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.startup.initramfs
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  settings = structure "kbd" {
    layout_catalog = field catalogs { default = "kbd"; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node.keyboard) layout;
      xkb_presence = settings.layout_catalog == "xkb";
      xkb_keymap = callPackage ./xkb_keymap { inherit layout; };
      keymap = if xkb_presence then "${xkb_keymap}" else layout;
      keymap_arguments = optional xkb_presence "--unicode" ++ [ keymap ];
      keymap_invocation = process.invocation loadkeys keymap_arguments;
      configuration = writeText "vconsole.conf" "KEYMAP=${keymap}\n";
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          start_steps = [
            (process.step "console_keyboard" keymap_invocation { })
          ];
        })
        (contribution ports.flavors.startup.initramfs {
          steps.console = [
            (process.step "console_keyboard" keymap_invocation device_succession)
          ];
          contents = optional xkb_presence keymap;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ lock_service ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ kbd ];
          configuration_files = [
            {
              path = "/etc/vconsole.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
