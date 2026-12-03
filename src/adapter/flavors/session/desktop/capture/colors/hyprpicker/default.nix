{ cymenixos, ... }:
let
  inherit (packages) hyprpicker;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (ports.flavors.session) desktop;
  key_bindings = [
    {
      chord = {
        modifiers = [ "SUPER" ];
        key = "U";
      };
      command = "hyprpicker";
    }
  ];
in
adapter {
  port = desktop.capture.colors;
  name = "hyprpicker";
  receivers = [
    desktop
    ports.preferences
  ];
  implementation = _: {
    contributions = [
      (contribution desktop { inherit key_bindings; })
      (contribution ports.preferences { programs = [ hyprpicker ]; })
    ];
  };
}
