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
    purpose = "screen_unlock";
    session = null;
  };
in
adapter {
  port = ports.flavors.identity.console;
  name = "kbd";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "early"
    "authentication"
    "root"
  ];
  required_realizations = [
    "authentication"
    "root"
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
      keymap_invocations = optional keymap_presence keymap_invocation;
      configuration = writeText "vconsole.conf" "KEYMAP=${keymap}\n";
      configuration_files = optional keymap_presence {
        path = "/etc/vconsole.conf";
        source = "${configuration}";
      };
    in
    {
      errors = description_errors ++ keyboard_concern.errors;
      interface.realization = {
        services = [ { phases.start = keymap_invocations; } ];
        early = [
          {
            phases.console = keymap_invocations;
            contents = optional (keymap_presence && xkb_presence) keymap;
          }
        ];
        authentication = [
          {
            services = [ lock_service ];
          }
        ];
        root = [
          {
            programs = [ kbd ];
            inherit configuration_files;
          }
        ];
      };
    };
}
