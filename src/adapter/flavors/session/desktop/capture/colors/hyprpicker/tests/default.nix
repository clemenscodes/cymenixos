{ cymenixos, platform, ... }:
let
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  desktop = {
    adapter = "hyprland";
    capture.colors.adapter = [ "hyprpicker" ];
  };
  colors = fixture.instance {
    scope = "session";
    key = "desktop.capture.colors.adapters.hyprpicker";
    flavor = fixture.desktop_flavor desktop;
  };
  values = path: contribution.values path colors.contributions;
  binding_summary = binding: {
    inherit (binding) command;
    inherit (binding.chord) modifiers key;
  };
in
[
  {
    name = "hyprpicker installs itself and the clipboard it copies into for its user";
    outcome = map fixture.program_name (values [ "programs" ]);
    expectation = [
      "hyprpicker"
      "wl-clipboard"
    ];
  }
  {
    name = "hyprpicker picks a color with the super key and U";
    outcome = map binding_summary (values [ "key_bindings" ]);
    expectation = [
      {
        modifiers = [ "SUPER" ];
        key = "U";
        command = "hyprpicker --autocopy";
      }
    ];
  }
  {
    name = "an instance of hyprpicker has no errors";
    outcome = colors.errors;
    expectation = [ ];
  }
]
