{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) lib wl-clipboard;
  inherit (lib) getExe optional;
  inherit (cymenixos)
    adapter
    contribution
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
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "hyprpicker" {
    package = field type.derivation { default = packages.hyprpicker; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (node) chords clipboard format;
      inherit (settings) package;
      copy_presence = clipboard == "clipboard_presence";
      arguments = [ "--format=${format}" ] ++ optional copy_presence "--autocopy";
      command = concatStringsSep " " ([ (getExe package) ] ++ arguments);
      binding = chord: { inherit chord command; };
      key_bindings = optional (chords.picking != null) (binding chords.picking);
      programs = [ package ] ++ optional copy_presence wl-clipboard;
    in
    {
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences { inherit programs; })
      ];
    };
}
