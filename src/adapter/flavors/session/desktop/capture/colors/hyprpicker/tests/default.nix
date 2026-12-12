{ cymenixos, platform, ... }:
let
  inherit (builtins) baseNameOf head match;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  desktop = colors_settings: {
    adapter = "hyprland";
    capture.colors = {
      adapter = [ "hyprpicker" ];
    }
    // colors_settings;
  };
  colors =
    colors_settings:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.colors.adapters.hyprpicker";
      flavor = fixture.desktop_flavor (desktop colors_settings);
    };
  values =
    colors_settings: path:
    contribution.values path (colors colors_settings).contributions;
  binding_summary = binding: {
    inherit (binding.chord) modifiers key;
    command = baseNameOf binding.command;
  };
  picking = {
    chords.picking = {
      modifiers = [ "SUPER" ];
      key = "U";
    };
  };
  copied_picking = picking // {
    clipboard = "clipboard_presence";
  };
  command =
    colors_settings: (head (values colors_settings [ "key_bindings" ])).command;
  arguments =
    colors_settings:
    head (match "[^ ]*/bin/hyprpicker (.*)" (command colors_settings));
in
[
  {
    name = "hyprpicker installs itself and no clipboard by default";
    outcome = map fixture.program_name (values { } [ "programs" ]);
    expectation = [ "hyprpicker" ];
  }
  {
    name = "hyprpicker installs the clipboard it copies into once the port says so";
    outcome = map fixture.program_name (values copied_picking [ "programs" ]);
    expectation = [
      "hyprpicker"
      "wl-clipboard"
    ];
  }
  {
    name = "hyprpicker binds no key by default";
    outcome = values { } [ "key_bindings" ];
    expectation = [ ];
  }
  {
    name = "hyprpicker picks a color on the chord of the port";
    outcome = map binding_summary (values picking [ "key_bindings" ]);
    expectation = [
      {
        modifiers = [ "SUPER" ];
        key = "U";
        command = "hyprpicker --format=hex";
      }
    ];
  }
  {
    name = "hyprpicker writes the declared format and copies it into the clipboard";
    outcome = arguments (copied_picking // { format = "rgb"; });
    expectation = "--format=rgb --autocopy";
  }
  {
    name = "an instance of hyprpicker has no errors";
    outcome = (colors { }).errors;
    expectation = [ ];
  }
]
