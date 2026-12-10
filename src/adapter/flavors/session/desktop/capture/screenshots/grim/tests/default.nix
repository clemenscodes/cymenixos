{ cymenixos, platform, ... }:
let
  inherit (builtins) filter head match;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  desktop = {
    adapter = "hyprland";
    capture.screenshots.adapter = [ "grim" ];
  };
  screenshots =
    extension:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.screenshots.adapters.grim";
      flavor = fixture.desktop_flavor desktop // extension;
    };
  directories = directory: {
    applications.files.directories = {
      adapter = "xdg_user_dirs";
      collections = {
        screenshots = directory;
        wallpapers = "Pictures/wallpaper";
      };
    };
  };
  values =
    extension: path: contribution.values path (screenshots extension).contributions;
  plain_values = values { };
  inherit (fixture) program_name;
  screenshot_directory =
    extension:
    let
      programs = values extension [ "programs" ];
      area_presence = program: program.name == "screenshot";
      program = head (filter area_presence programs);
    in
    match ".*file=\"[$]HOME/([^\"]*)/[$].*" program.text;
  binding_summary = binding: {
    inherit (binding) command;
    inherit (binding.chord) modifiers key;
  };
in
[
  {
    name = "grim installs its programs";
    outcome = map program_name (plain_values [ "programs" ]);
    expectation = [
      "grim"
      "slurp"
      "wl-clipboard"
      "screenshot"
      "fullscreenshot"
    ];
  }
  {
    name = "grim takes a part of the screen with the super key, the whole screen with shift";
    outcome = map binding_summary (plain_values [ "key_bindings" ]);
    expectation = [
      {
        modifiers = [ "SUPER" ];
        key = "S";
        command = "screenshot";
      }
      {
        modifiers = [
          "SUPER"
          "SHIFT"
        ];
        key = "D";
        command = "fullscreenshot";
      }
    ];
  }
  {
    name = "grim saves into the directory of the screenshots of the person";
    outcome = {
      default_directory = screenshot_directory { };
      own_directory = screenshot_directory (directories "Shots");
    };
    expectation = {
      default_directory = [ "Pictures/screenshots" ];
      own_directory = [ "Shots" ];
    };
  }
  {
    name = "grim and the desktop without the directories of the person are errors of their needs";
    outcome =
      map (stated_error: stated_error.variant)
        (screenshots {
          applications = { };
        }).errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
      "dependency_absence"
      "dependency_absence"
    ];
  }
]
