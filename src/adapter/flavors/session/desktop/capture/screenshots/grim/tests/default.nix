{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    filter
    head
    match
    ;
  inherit (cymenixos)
    filling
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    [ stated_instance.interface ]
    ++ channel_values "desktop" cymenixos.linux.structures.channels.desktop
    ++ channel_values "home" cymenixos.linux.structures.channels.home;
  grim =
    cymenixos.tree.nodes."flavors/session/desktop/capture/screenshots".adapters.grim;
  desktop = screenshots_settings: {
    adapter = "hyprland";
    capture.screenshots = {
      adapter = [ "grim" ];
    }
    // screenshots_settings;
  };
  screenshots =
    screenshots_settings: extension:
    fixture.instance {
      scope = "session";
      key = "desktop.capture.screenshots.adapters.grim";
      flavor = fixture.desktop_flavor (desktop screenshots_settings) // extension;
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
    screenshots_settings: path:
    cymenixos.linux.field_values path (
      offered_values (screenshots screenshots_settings { })
    );
  plain_values = values { };
  inherit (fixture) program_name;
  program_text =
    screenshots_settings: name:
    let
      programs = values screenshots_settings [ "programs" ];
      name_presence = program: program.name == name;
    in
    (head (filter name_presence programs)).text;
  area_text =
    screenshots_settings: program_text screenshots_settings "screenshot";
  display_text =
    screenshots_settings: program_text screenshots_settings "fullscreenshot";
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  screenshot_directory =
    extension:
    let
      programs = cymenixos.linux.field_values [
        "programs"
      ] (offered_values (screenshots { } extension));
      area_presence = program: program.name == "screenshot";
      program = head (filter area_presence programs);
    in
    match ".*file=\"[$]HOME/([^\"]*)/[$].*" program.text;
  binding_summary = binding: {
    inherit (binding) command;
    inherit (binding.chord) modifiers key;
  };
  chords = {
    area = {
      modifiers = [ "SUPER" ];
      key = "S";
    };
    display = {
      modifiers = [
        "SUPER"
        "SHIFT"
      ];
      key = "D";
    };
  };
  copied_area.clipboard.area = true;
  theme.appearance.theme.adapter = "catppuccin";
  themed_area_text =
    screenshots_settings:
    let
      programs = cymenixos.linux.field_values [
        "programs"
      ] (offered_values (screenshots screenshots_settings theme));
      area_presence = program: program.name == "screenshot";
    in
    (head (filter area_presence programs)).text;
  bare_selection = text_presence "geometry=[$]\\([^ ]*/bin/slurp\\)";
  border_exception.appearance.theme.palette.border = "#102030";
  theme_absence.appearance.theme = null;
  error_variant = stated_error: stated_error.variant;
  filled_settings = filling {
    type = grim.settings;
    value = { };
  };
in
[
  {
    name = "grim installs its programs and no clipboard by default";
    outcome = map program_name (plain_values [ "programs" ]);
    expectation = [
      "grim"
      "slurp"
      "screenshot"
      "fullscreenshot"
    ];
  }
  {
    name = "grim installs the clipboard once a capture copies into it";
    outcome = map program_name (values copied_area [ "programs" ]);
    expectation = [
      "grim"
      "slurp"
      "wl-clipboard"
      "screenshot"
      "fullscreenshot"
    ];
  }
  {
    name = "grim binds no key by default";
    outcome = plain_values [ "key_bindings" ];
    expectation = [ ];
  }
  {
    name = "grim binds the chords of the port to the area and to the display";
    outcome = map binding_summary (values { inherit chords; } [ "key_bindings" ]);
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
    name = "grim saves into the directory of the screenshots of the account";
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
    name = "grim names a file the way grim does by default and by the declared pattern";
    outcome = {
      default_name = text_presence "date [+]%Y%m%d_%Hh%Mm%Ss_grim[)][.]png" (
        area_text { }
      );
      declared_name = text_presence "date [+]%s[)][.]jpeg" (area_text {
        file = {
          name = "%s";
          format = "jpeg";
        };
      });
      declared_type = text_presence "-t jpeg" (display_text {
        file.format = "jpeg";
      });
    };
    expectation = {
      default_name = true;
      declared_name = true;
      declared_type = true;
    };
  }
  {
    name = "grim copies an area into the clipboard only when the port says so";
    outcome = {
      default_copy = text_presence "wl-copy" (area_text { });
      declared_copy = text_presence "tee \"[$]file\" [|] wl-copy" (
        area_text copied_area
      );
      display_copy = text_presence "wl-copy" (display_text copied_area);
    };
    expectation = {
      default_copy = false;
      declared_copy = true;
      display_copy = false;
    };
  }
  {
    name = "grim trims no border by default and the declared width of it";
    outcome = {
      default_border = filled_settings.border.width;
      default_trimming = text_presence "shave" (area_text { });
      declared_trimming = text_presence "magick - -shave 1x1 png:-" (area_text {
        adapters.grim.border.width = 1;
      });
    };
    expectation = {
      default_border = 0;
      default_trimming = false;
      declared_trimming = true;
    };
  }
  {
    name = "grim selects an area in the colours of slurp without a theme";
    outcome = {
      bare = bare_selection (area_text { });
      colored = text_presence "slurp -c" (area_text { });
    };
    expectation = {
      bare = true;
      colored = false;
    };
  }
  {
    name = "grim selects an area with the border and the overlay of the palette of the theme";
    outcome = {
      border = text_presence "slurp -c '#[0-9a-f]{6}' " (themed_area_text { });
      overlay = text_presence " -b '#[0-9a-f]{8}'[)]" (themed_area_text { });
    };
    expectation = {
      border = true;
      overlay = true;
    };
  }
  {
    name = "an exception of the palette at the node wins over the theme of the selection";
    outcome = text_presence "slurp -c '#102030' " (
      themed_area_text border_exception
    );
    expectation = true;
  }
  {
    name = "an absence of the theme at the node retains the colours of slurp";
    outcome = bare_selection (themed_area_text theme_absence);
    expectation = true;
  }
  {
    name = "an exception of the theme without a theme is an error of the concern";
    outcome = map error_variant (screenshots border_exception { }).errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name = "grim without the directories of the account is an error of its need";
    outcome =
      map (stated_error: stated_error.variant)
        (screenshots { } {
          applications = { };
        }).errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
]
