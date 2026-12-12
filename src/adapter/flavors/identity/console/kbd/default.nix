{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    callPackage
    kbd
    lib
    writeText
    ;
  inherit (lib) defaultTo optional;
  inherit (cymenixos)
    adapter
    contribution
    error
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
  description_error = error.mismatch.type {
    path = [ "keyboard" ];
    expectation = "a model, a variant or options only with the layout catalog xkb";
    finding = "a model, a variant or options with the layout catalog kbd";
  };
  neutral_keyboard = {
    model = null;
    layout = null;
    variant = null;
    options = [ ];
    repetition = null;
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
      dependencies,
      ...
    }:
    let
      keyboard_concern = cymenixos.concern {
        port = ports.flavors.input.keyboard;
        interface = defaultTo neutral_keyboard (
          cymenixos.appearance.shared_interface dependencies.keyboard
        );
        exception = node.keyboard;
        path = [ "keyboard" ];
      };
      keyboard = keyboard_concern.value;
      layout = if keyboard == null then null else keyboard.layout;
      keymap_presence = layout != null;
      xkb_presence = settings.layout_catalog == "xkb";
      xkb_keymap = callPackage ./xkb_keymap {
        inherit (keyboard)
          layout
          model
          variant
          options
          ;
      };
      exception = node.keyboard;
      description_presence =
        exception.model != null
        || exception.variant != null
        || (exception.options != null && exception.options != [ ]);
      description_errors = optional (
        description_presence && !xkb_presence
      ) description_error;
      keymap = if xkb_presence then "${xkb_keymap}" else layout;
      keymap_arguments = optional xkb_presence "--unicode" ++ [ keymap ];
      keymap_invocation = process.invocation loadkeys keymap_arguments;
      start_steps = optional keymap_presence (
        process.step "console_keyboard" keymap_invocation { }
      );
      initramfs_steps = optional keymap_presence (
        process.step "console_keyboard" keymap_invocation device_succession
      );
      configuration = writeText "vconsole.conf" "KEYMAP=${keymap}\n";
      configuration_files = optional keymap_presence {
        path = "/etc/vconsole.conf";
        source = "${configuration}";
      };
    in
    {
      errors = description_errors ++ keyboard_concern.errors;
      contributions = [
        (contribution ports.flavors.startup.init { inherit start_steps; })
        (contribution ports.flavors.startup.initramfs {
          steps.console = initramfs_steps;
          contents = optional (keymap_presence && xkb_presence) keymap;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ lock_service ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ kbd ];
          inherit configuration_files;
        })
      ];
    };
}
