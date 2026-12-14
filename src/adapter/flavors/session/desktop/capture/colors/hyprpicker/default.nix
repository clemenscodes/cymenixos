{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) lib wl-clipboard;
  inherit (lib) getExe optional;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
in
adapter {
  port = desktop.capture.colors;
  name = "hyprpicker";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  settings = structure "hyprpicker" {
    package = field type.derivation { default = packages.hyprpicker; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (node) chords clipboard format;
      inherit (settings) package;
      arguments = [ "--format=${format}" ] ++ optional clipboard "--autocopy";
      command = concatStringsSep " " ([ (getExe package) ] ++ arguments);
      binding = chord: { inherit chord command; };
      key_bindings = optional (chords.picking != null) (binding chords.picking);
      programs = [ package ] ++ optional clipboard wl-clipboard;
    in
    {
      interface = {
        inherit key_bindings;
        realization.home = [ { inherit programs; } ];
      };
    };
}
