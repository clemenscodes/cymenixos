{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    concatStringsSep
    elem
    filter
    head
    mapAttrs
    match
    removeAttrs
    replaceStrings
    ;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.packages) lib writeText;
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
    channel_values "home" cymenixos.linux.structures.channels.home
    ++ channel_values "authorization" cymenixos.linux.structures.channels.authorization;
  hyprland = cymenixos.tree.nodes."flavors/session/desktop".adapters.hyprland;
  desktop_node = node_settings: { adapter = "hyprland"; } // node_settings;
  default_node = desktop_node { };
  rule_node = rule: desktop_node { window_rules = [ rule ]; };
  desktop_instance =
    {
      desktop,
      extension ? { },
      alice ? { },
    }:
    fixture.instance {
      scope = "session";
      key = "desktop";
      flavor = fixture.desktop_flavor desktop // extension;
      inherit alice;
    };
  values =
    arguments: path:
    cymenixos.linux.field_values path (offered_values (desktop_instance arguments));
  desktop_values = desktop: values { inherit desktop; };
  entry_path = entry: entry.path;
  inherit (fixture) program_name;
  configuration_path = ".config/hypr/hyprland.lua";
  configuration_source =
    arguments:
    fixture.file_source configuration_path (
      offered_values (desktop_instance arguments)
    );
  file_text = _: text: text;
  text_packages = cymenixos.packages // {
    writeText = file_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_hyprland = import ../. { cymenixos = text_cymenixos; };
  dependency_keys = {
    lock = "session.desktop.lock.screen";
    directories = "applications.files.directories";
    keyboard = "input.keyboard";
    pointer = "input.pointer";
    cursor = "appearance.cursor";
    theme = "appearance.theme";
  };
  configuration_text =
    {
      desktop,
      extension ? { },
      alice ? { },
      received_namings ? [ ],
      terminals ? { },
      roles ? { },
      adapter_settings ? desktop.adapters.hyprland or { },
    }:
    let
      assembly = fixture.machine {
        flavor = fixture.desktop_flavor desktop // extension;
        inherit alice;
      };
      inherit (assembly.outcome) interfaces;
      dependency =
        _: key: interfaces."preferences.alice.flavors.console.${key}" or null;
      node = filling {
        type = hyprland.port.settings;
        value = removeAttrs desktop [
          "adapter"
          "adapters"
        ];
      };
      settings = filling {
        type = hyprland.settings;
        value = adapter_settings;
      };
      outcome = text_hyprland.implementation {
        inherit node settings;
        dependencies =
          mapAttrs dependency dependency_keys
          // {
            fonts.text = dependency null "appearance.fonts.text";
            inherit terminals;
            dictation = null;
            mail.clients = { };
            authentication = null;
            capture = {
              colors = { };
              recording = { };
              screenshots = { };
            };
            panels = { };
          }
          // roles
          // {
            realizations.desktop = map (value: {
              path = [ "agent" ];
              entry_names = { };
              inherit value;
            }) received_namings;
          };
        entries = {
          user = "alice";
          flavor = "console";
        };
      };
    in
    fixture.file_source configuration_path (
      outcome.interface.realization.home
      ++ outcome.interface.realization.authorization
    );
  configuration_file = text: "${writeText "hyprland.lua" text}";
  configuration_identity =
    arguments:
    configuration_source arguments
    == configuration_file (configuration_text arguments);
  desktop_arguments = desktop: { inherit desktop; };
  desktop_text = desktop: configuration_text (desktop_arguments desktop);
  extension_arguments = extension: {
    desktop = default_node;
    inherit extension;
  };
  extension_text = extension: configuration_text (extension_arguments extension);
  line_presence = pattern: text: match "(.*\n)?${pattern}\n.*" text != null;
  default_text = desktop_text default_node;
  translucent_node = desktop_node {
    appearance.theme.palette = {
      accent = "#33ccffee";
      highlight = "#00ff99ee";
      border = "#595959aa";
    };
  };
  translucent_arguments = {
    desktop = translucent_node;
    extension = theme;
  };
  translucent_text = configuration_text translucent_arguments;
  translucent_presence = text_presence translucent_text;
  active_translucent_pattern = concatStringsSep ", " [
    ".*active_border.*rgb[(]\"#33ccffee\"[)]"
    "rgb[(]\"#00ff99ee\"[)].*"
  ];
  text_presence = text: pattern: line_presence pattern text;
  default_security = (fixture.desktop_flavor default_node).security;
  grantless_security = default_security // {
    authorization.adapter = "polkit";
  };
  authorizationless_security = removeAttrs default_security [ "authorization" ];
  security_errors =
    security:
    (desktop_instance {
      desktop = default_node;
      extension = { inherit security; };
    }).errors;
  authorization_needs =
    let
      inherit (desktop_instance { desktop = default_node; }) realization;
    in
    (filling {
      type = cymenixos.linux.structures.channels.authorization;
      value = head realization.authorization;
    }).needs;
  need_summary = need: {
    inherit (need) principal role_key actions;
    resource_name = need.resource.name;
  };
  grant_absence = account_name: {
    variant = "grant_absence";
    path = [
      "flavors"
      "console"
      "security"
      "authorization"
      "accounts"
      account_name
      "grants"
    ];
    inherit account_name;
    role_key = "flavors.(flavor).session.desktop";
    resource_name = "graphics";
    action_name = "use";
  };
  error_variant = stated_error: stated_error.variant;
  error_variants =
    arguments: map error_variant (desktop_instance arguments).errors;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = hyprland.settings;
        inherit value;
      }
    );
  port_settings_errors =
    value:
    map error_variant (
      type.errors {
        type = hyprland.port.settings;
        inherit value;
      }
    );
  filled_port_settings = filling {
    type = hyprland.port.settings;
    value = { };
  };
  window_rule = {
    class = "kitty";
  };
  filled_rule = filling {
    type = hyprland.port.settings.fields.window_rules.type.element;
    value = window_rule;
  };
  rule_errors = rule: port_settings_errors { window_rules = [ rule ]; };
  keyboard = keyboard_settings: {
    input.keyboard = {
      adapter = "xkb";
      layout = "de";
    }
    // keyboard_settings;
  };
  pointer = pointer_settings: {
    input = (keyboard { }).input // {
      pointer = {
        adapter = "libinput";
      }
      // pointer_settings;
    };
  };
  wallpapers = directory: {
    applications.files.directories = {
      adapter = "xdg_user_dirs";
      collections.wallpapers = directory;
    };
  };
  program_text =
    name: desktop: extension:
    let
      programs = values { inherit desktop extension; } [ "programs" ];
      name_presence = program: program.name == name;
    in
    (head (filter name_presence programs)).text;
  wallpaper_text = program_text "random-wallpaper";
  rotation_node = desktop_node {
    wallpapers.rotation.interval.milliseconds = 3600000;
  };
  rotation_text = program_text "wallpaper" rotation_node { };
  wallpaper_presence =
    pattern: match pattern (wallpaper_text default_node { }) != null;
  wallpaper_directory =
    extension:
    match ".*wallpapers=\"[$]HOME/([^\"]*)\".*" (
      wallpaper_text default_node extension
    );
  collection_node = desktop_node {
    wallpapers.collection = {
      type = "derivation";
      outPath = "/walls";
    };
  };
  wallpaper_sources =
    desktop:
    match ".*find \"[$]wallpapers\" ([^ ]*) ?-mindepth.*" (
      wallpaper_text desktop { }
    );
  lid_node = desktop_node { lid.display = "eDP-1"; };
  binding_node = desktop_node {
    key_bindings = [
      {
        chord.key = "F12";
        command = "true";
      }
    ];
  };
  cursor = {
    appearance.cursor.adapter = "bibata";
  };
  large_cursor_node = desktop_node { appearance.cursor.size = 48; };
  soundless_session = removeAttrs (fixture.desktop_flavor default_node).session [
    "audio"
  ];
  theme.appearance.theme.adapter = "catppuccin";
  default_instance = desktop_instance { desktop = default_node; };
  layout_keyboard = keyboard {
    layout = "us";
    variant = "nodeadkeys";
    options = [ "ctrl:nocaps" ];
  };
  repetition_keyboard = keyboard {
    repetition = {
      delay = 300;
      rate = 50;
    };
  };
  flat_pointer = pointer { acceleration = "flat_profile"; };
  natural_pointer = pointer { natural_scrolling = true; };
  traditional_pointer = pointer { natural_scrolling = false; };
  plain_pointer = pointer { };
  large_cursor_arguments = {
    desktop = large_cursor_node;
    extension = cursor;
  };
  floating_rule = window_rule // {
    arrangement = "floating_window";
  };
  floating_rule_node = rule_node floating_rule;
  monitor_node = desktop_node {
    adapters.hyprland.monitors.rules = [
      {
        output = "desc:ASUSTek COMPUTER INC PG32UCDP";
        mode = "3840x2160@240";
        position = "0x0";
        high_range = {
          standard_minimal_luminance = "0.005";
          standard_maximal_luminance = 200;
        };
      }
      {
        output = "DP-1";
      }
    ];
  };
  monitor_text = desktop_text monitor_node;
  high_range_pattern = concatStringsSep ", " [
    "hl.monitor[(][{] output = \"desc:ASUSTek COMPUTER INC PG32UCDP\""
    "mode = \"3840x2160@240\""
    "position = \"0x0\""
    "scale = 1"
    "cm = \"hdr\""
    "bitdepth = 10"
    "sdr_eotf = \"gamma22\""
    "sdr_min_luminance = 0.005"
    "sdr_max_luminance = 200"
    "sdrsaturation = 1.0 [}][)]"
  ];
  plain_monitor_pattern = concatStringsSep ", " [
    "hl.monitor[(][{] output = \"DP-1\""
    "mode = \"preferred\""
    "position = \"auto\""
    "scale = 1 [}][)]"
  ];
  rendering_pattern = "hl.config[(][{] render = [{] direct_scanout = 0.*";
  floating_rule_pattern = concatStringsSep "" [
    "hl.window_rule[(][{] match = [{] class = \"kitty\" [}]"
    ", float = true [}][)]"
  ];
  start_node = desktop_node { start_commands = [ "true" ]; };
  literal_presence = line: text: line_presence (lib.escapeRegex line) text;
  chord = modifiers: key: { inherit modifiers key; };
  repeated_chord =
    modifiers: key:
    chord modifiers key
    // {
      repetition = true;
    };
  chord_node = desktop_node {
    chords = {
      window = {
        closure = chord [ "SUPER" ] "Q";
        resizing.right = repeated_chord [
          "SUPER"
          "SHIFT"
        ] "L";
      };
      focus.left = repeated_chord [ "SUPER" ] "H";
      workspace.focus = [
        (chord [ "SUPER" ] "1")
        (chord [ "SUPER" ] "2")
      ];
      workspace.neighbours.wheel.next = chord [ "SUPER" ] "mouse_down";
      pointer.dragging = chord [ "ALT" ] "mouse:272";
      passthrough = chord [
        "SUPER"
        "SHIFT"
      ] "Q";
    };
    window.resizing.increment = 10;
  };
  chord_text = desktop_text chord_node;
  incrementless_node = desktop_node {
    chords.window.resizing.left = chord [ "SUPER" ] "H";
  };
  colliding_node = desktop_node {
    chords.window.closure = chord [ "SUPER" ] "Q";
    key_bindings = [
      {
        chord = chord [ "SUPER" ] "q";
        command = "true";
      }
    ];
  };
  layout_node = desktop_node {
    layout = {
      arrangement = "master_arrangement";
      gaps = {
        inner = 6;
        outer = 12;
      };
    };
    decoration = {
      border.size = 2;
      rounding = 4;
    };
    focus.pointer_following = false;
    display.wake_events = [
      "key_press"
      "pointer_motion"
    ];
  };
  layout_text = desktop_text layout_node;
  hyprland_node = desktop_node {
    adapters.hyprland = {
      decoration = {
        blur = {
          visibility = true;
          passes = 2;
          size = 4;
          noise = "0.02";
          contrast = "0.9";
          brightness = "0.9";
          vibrancy = {
            level = "0.2";
            darkness = "0.1";
          };
          special_workspaces = false;
        };
        border.gradient.angle = 45;
      };
      branding = {
        logo = false;
        splash = false;
      };
      ecosystem.news = false;
      workspaces.cycling = true;
      swallowing.class = "^(kitty)$";
      monitors.fallback = {
        mode = "highrr";
        position = "auto";
        scale = "1";
      };
    };
  };
  hyprland_arguments = {
    desktop = hyprland_node;
    extension = theme;
  };
  hyprland_text = configuration_text hyprland_arguments;
  restoration_node = desktop_node {
    lid.display = "eDP-1";
    adapters.hyprland.lid.restoration = {
      mode = "preferred";
      position = "0x0";
      scale = "1";
    };
  };
  programs_node = desktop_node {
    adapters.hyprland.programs = [ cymenixos.packages.brightnessctl ];
  };
  restoration_rule =
    desktop:
    match ".*(hl[.]monitor[(][{] output = \"eDP-1\", mode[^}]*[}]).*" (
      program_text "lidhandle" desktop { }
    );
  compositor_pattern = "hl.config[(][{] (general|decoration|input|misc|binds|ecosystem) = .*";
  compositor_presence = line_presence compositor_pattern;
  terminal_interface = {
    application = {
      command = "kitty";
      media_types = [ ];
    };
    default = true;
  };
  terminal_naming = window_class: {
    command = "kitty";
    desktop_entry = null;
    inherit window_class;
  };
  swallowing_text =
    swallowing: window_class:
    configuration_text {
      desktop = default_node;
      adapter_settings = { inherit swallowing; };
      terminals.kitty = terminal_interface;
      received_namings = [ { terminals = [ (terminal_naming window_class) ]; } ];
    };
  swallow_pattern =
    class: "hl.config[(][{] misc = [{] swallow_regex = \"${class}\" [}] [}][)]";
  swallowing_errors =
    swallowing:
    error_variants {
      desktop = desktop_node { adapters.hyprland = { inherit swallowing; }; };
    };
  shadow_node = desktop_node { appearance.theme.palette.shadow = "#1a1a1aee"; };
  fonts.appearance.fonts = {
    adapter = "fontconfig";
    text.adapter = "iosevka_nerd_font";
  };
  font_text =
    desktop:
    configuration_text {
      inherit desktop;
      extension = fonts;
    };
  font_pattern = "hl.config[(][{] misc = [{] font_family = \"([^\"]*)\" [}] [}][)]";
  font_family =
    text: fixture.second_capture (match "(.*\n)?${font_pattern}\n.*" text);
  input_text =
    input:
    desktop_text (desktop_node {
      inherit input;
    });
  alice_keyboard_arguments = {
    desktop = default_node;
    alice.input.keyboard.layout = "us";
  };
  configuration_arguments =
    map desktop_arguments [
      default_node
      lid_node
      (rule_node window_rule)
      floating_rule_node
      binding_node
      start_node
      chord_node
      layout_node
      rotation_node
    ]
    ++ map extension_arguments [
      layout_keyboard
      repetition_keyboard
      flat_pointer
      natural_pointer
      traditional_pointer
      plain_pointer
      cursor
      theme
    ]
    ++ [
      large_cursor_arguments
      translucent_arguments
      alice_keyboard_arguments
      hyprland_arguments
    ]
    ++ map (extension: {
      desktop = default_node;
      inherit extension;
    }) [ fonts ];
in
[
  {
    name =
      "hyprland places its configuration and its language server file, and no preference of"
      + " the portals, which the port of the portals declares";
    outcome = map entry_path (desktop_values default_node [ "files" ]);
    expectation = [
      ".config/hypr/hyprland.lua"
      ".config/hypr/.luarc.json"
    ];
  }
  {
    name =
      "hyprland installs hyprctl, the program of its wallpapers and the bus"
      + " of accessibility, and no rotation of the wallpapers by default";
    outcome = map program_name (desktop_values default_node [ "programs" ]);
    expectation = [
      "hyprland"
      "awww"
      "at-spi2-core"
      "random-wallpaper"
    ];
  }
  {
    name = "hyprland sets no variable of the session of its user";
    outcome = fixture.session_variables (offered_values default_instance);
    expectation = [ ];
  }
  {
    name = "the interface of hyprland names the entry of its session and its display protocol";
    outcome = {
      inherit (default_instance.interface.application) media_types;
      inherit (head default_instance.realization.applications) desktop_entry;
      inherit (default_instance.interface) display_protocol;
      control_protocol = default_instance.interface ? control_protocol;
    };
    expectation = {
      desktop_entry = "hyprland.desktop";
      media_types = [ ];
      display_protocol = "wayland";
      control_protocol = false;
    };
  }
  {
    name = "hyprland serves a panel that requires the sockets of hyprland";
    outcome =
      (desktop_instance {
        desktop = desktop_node { panel.adapter = [ "quickshell" ]; };
      }).errors;
    expectation = [ ];
  }
  {
    name = "hyprland switches every display off and on through the power management of hyprctl";
    outcome = default_instance.interface.display.power;
    expectation =
      let
        hyprctl = "${cymenixos.packages.hyprland}/bin/hyprctl";
      in
      {
        deactivation = "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"off\" })'";
        activation = "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"on\" })'";
      };
  }
  {
    name =
      "hyprland refuses two bindings of one chord, whatever the order of their modifiers,"
      + " since it would run both";
    outcome =
      let
        binding = modifiers: command: {
          chord = {
            inherit modifiers;
            key = "t";
          };
          inherit command;
        };
      in
      lib.unique (
        map cymenixos.error.description
          (desktop_instance {
            desktop = desktop_node {
              key_bindings = [
                (binding [
                  "SUPER"
                  "CTRL"
                ] "first")
                (binding [
                  "CTRL"
                  "SUPER"
                ] "second")
              ];
            };
          }).errors
      );
    expectation = [
      (
        "preferences.alice.flavors.console.session.desktop.key_bindings: expected one binding"
        + " for each chord, since Hyprland runs every binding of a chord, found several bindings"
        + " of CTRL + SUPER + T"
      )
      (
        "preferences.bob.flavors.console.session.desktop.key_bindings: expected one binding"
        + " for each chord, since Hyprland runs every binding of a chord, found several bindings"
        + " of CTRL + SUPER + T"
      )
    ];
  }
  {
    name = "the package of hyprland is a derivation, never a text";
    outcome = settings_errors { package = "hyprland"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a desktop has no window rule by default";
    outcome = filled_port_settings.window_rules;
    expectation = [ ];
  }
  {
    name = "a window rule tiles and does not center by default";
    outcome = {
      inherit (filled_rule) arrangement centering opacity;
    };
    expectation = {
      arrangement = "tiled_window";
      centering = false;
      opacity = null;
    };
  }
  {
    name = "the centering of a window rule is a boolean, never a position";
    outcome = rule_errors (window_rule // { centering = "middle"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an arrangement of a window rule is a noun, never floating alone";
    outcome = rule_errors (window_rule // { arrangement = "floating"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a window rule without its class misses a field";
    outcome = rule_errors { arrangement = "floating_window"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the display of the lid adds the program that handles the lid";
    outcome = map program_name (desktop_values lid_node [ "programs" ]);
    expectation = [
      "hyprland"
      "awww"
      "at-spi2-core"
      "random-wallpaper"
      "lidhandle"
    ];
  }
  {
    name = "every configuration the cases read is the configuration of the machine";
    outcome = map configuration_identity configuration_arguments;
    expectation = map (_: true) configuration_arguments;
  }
  {
    name = "the display of the lid binds the switch of the lid also while locked";
    outcome = line_presence (
      "hl.bind[(]\"switch:on:Lid Switch\", "
      + "hl.dsp.exec_cmd[(]\"lidhandle on\"[)], [{] locked = true [}][)]"
    ) (desktop_text lid_node);
    expectation = true;
  }
  {
    name = "the keyboard of the flavor is the input of hyprland";
    outcome = map (text_presence default_text) [
      "    [[]\"kb_layout\"[]] = \"de\","
      "    [[]\"kb_variant\"[]] = \"\","
      "    [[]\"kb_options\"[]] = \"\","
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the layout, the variant and the options of the keyboard reach hyprland";
    outcome =
      let
        text = extension_text layout_keyboard;
      in
      map (text_presence text) [
        "    [[]\"kb_layout\"[]] = \"us\","
        "    [[]\"kb_variant\"[]] = \"nodeadkeys\","
        "    [[]\"kb_options\"[]] = \"ctrl:nocaps\","
      ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the repetition of the keyboard is its delay and its rate";
    outcome =
      let
        text = extension_text repetition_keyboard;
      in
      map (text_presence text) [
        "    [[]\"repeat_delay\"[]] = 300,"
        "    [[]\"repeat_rate\"[]] = 50,"
      ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "the acceleration of the pointer is its profile";
    outcome = line_presence "    [[]\"accel_profile\"[]] = \"flat\"," (
      extension_text flat_pointer
    );
    expectation = true;
  }
  {
    name = "the direction of scrolling is natural or traditional";
    outcome = {
      natural = line_presence "    [[]\"natural_scroll\"[]] = true," (
        extension_text natural_pointer
      );
      traditional = line_presence "    [[]\"natural_scroll\"[]] = false," (
        extension_text traditional_pointer
      );
    };
    expectation = {
      natural = true;
      traditional = true;
    };
  }
  {
    name = "a pointer that states nothing states no scrolling";
    outcome = line_presence ".*natural_scroll.*" (extension_text plain_pointer);
    expectation = false;
  }
  {
    name = "the cursor of the appearance is set by its name and its size";
    outcome = line_presence ".*/bin/hyprctl setcursor Bibata-Modern-Classic 16\"[)]" (
      extension_text cursor
    );
    expectation = true;
  }
  {
    name = "an exception of the size of the cursor wins over the cursor";
    outcome = line_presence ".*/bin/hyprctl setcursor Bibata-Modern-Classic 48\"[)]" (
      configuration_text large_cursor_arguments
    );
    expectation = true;
  }
  {
    name = "hyprland sets no variable of the cursor, which the cursor owns";
    outcome = line_presence ".*XCURSOR.*" (extension_text cursor);
    expectation = false;
  }
  {
    name = "the palette of the theme colors the borders of the windows";
    outcome = {
      active = line_presence ".*active_border.*rgb[(]\"#8aadf4\"[)], rgb[(]\"#f4dbd6\"[)].*" (
        extension_text theme
      );
      inactive = line_presence ".*inactive_border.*rgb[(]\"#494d64\"[)]" (
        extension_text theme
      );
    };
    expectation = {
      active = true;
      inactive = true;
    };
  }
  {
    name = "the exception of the desktop colors the borders with an opacity";
    outcome = {
      active = translucent_presence active_translucent_pattern;
      inactive = translucent_presence ".*inactive_border.*rgb[(]\"#595959aa\"[)]";
      opacity = translucent_presence ".*return \"rgba[(]\" .. digits .. \"[)]\"";
    };
    expectation = {
      active = true;
      inactive = true;
      opacity = true;
    };
  }
  {
    name = "hyprland keeps its own colors without a theme";
    outcome = line_presence ".*active_border.*" default_text;
    expectation = false;
  }
  {
    name = "a window rule matches its class";
    outcome = line_presence "hl.window_rule[(][{] match = [{] class = \"kitty\" [}] [}][)]" (
      desktop_text (rule_node window_rule)
    );
    expectation = true;
  }
  {
    name = "a monitor of high range states its colors, and the rendering follows it";
    outcome = {
      high_range = line_presence high_range_pattern monitor_text;
      plain = line_presence plain_monitor_pattern monitor_text;
      rendering = line_presence rendering_pattern monitor_text;
      default_rendering = line_presence rendering_pattern default_text;
    };
    expectation = {
      high_range = true;
      plain = true;
      rendering = true;
      default_rendering = false;
    };
  }
  {
    name = "a floating window floats";
    outcome = line_presence floating_rule_pattern (desktop_text floating_rule_node);
    expectation = true;
  }
  {
    name = "a key binding of the desktop is a binding of hyprland";
    outcome = line_presence "hl.bind[(]\"F12\", hl.dsp.exec_cmd[(]\"true\"[)][)]" (
      desktop_text binding_node
    );
    expectation = true;
  }
  {
    name = "a key binding of a role reaches hyprland through the port of that role";
    outcome =
      line_presence "hl.bind[(]\"F11\", hl.dsp.exec_cmd[(]\"panel\"[)][)]"
        (configuration_text {
          desktop = default_node;
          roles.panels.quickshell = {
            notifications = null;
            tray = true;
            key_bindings = [
              {
                chord = {
                  modifiers = [ ];
                  key = "F11";
                };
                command = "panel";
                repetition = false;
                lock_validity = false;
              }
            ];
          };
        });
    expectation = true;
  }
  {
    name = "hyprland starts the agent of the authentication its port offers";
    outcome = line_presence "  hl.exec_cmd[(]\"agent\"[)]" (configuration_text {
      desktop = default_node;
      roles.authentication.agent = "agent";
    });
    expectation = true;
  }
  {
    name = "a start command of the desktop runs at the start of hyprland";
    outcome = line_presence "  hl.exec_cmd[(]\"true\"[)]" (desktop_text start_node);
    expectation = true;
  }
  {
    name = "the layout of the keyboard of alice wins over that of the flavor";
    outcome = line_presence "    [[]\"kb_layout\"[]] = \"us\"," (
      configuration_text alice_keyboard_arguments
    );
    expectation = true;
  }
  {
    name = "the wallpapers come from the directory of the wallpapers of alice";
    outcome = {
      default_directory = wallpaper_directory { };
      own_directory = wallpaper_directory (wallpapers "Walls");
    };
    expectation = {
      default_directory = [ "Pictures/wallpaper" ];
      own_directory = [ "Walls" ];
    };
  }
  {
    name = "the wallpapers come from a collection the desktop states beside the directory of alice";
    outcome = map wallpaper_sources [
      default_node
      collection_node
    ];
    expectation = [
      [ "" ]
      [ "/walls" ]
    ];
  }
  {
    name = "the wallpapers are the images of their directories alone";
    outcome = map wallpaper_presence [
      ".*[(] -iname '[*][.]bmp' -o [^)]*-iname '[*][.]png' -o [^)]*[)].*"
      ".*README.*"
    ];
    expectation = [
      true
      false
    ];
  }
  {
    name = "the wait for the daemon of the wallpapers ends after ten seconds";
    outcome = wallpaper_presence ".*-ge 100 ];[^:]*error: random-wallpaper: .*";
    expectation = true;
  }
  {
    name = "a wallpaper that awww cannot show leaves the next one its turn";
    outcome = wallpaper_presence ".*if awww img [^;]*; then.*not shown.*done <<< .*";
    expectation = true;
  }
  {
    name = "the rotation of the wallpapers survives a wallpaper that fails";
    outcome =
      match ".*if ! random-wallpaper; then.*sleep 3600.*" rotation_text != null;
    expectation = true;
  }
  {
    name = "the programs of hyprland follow every program its settings state";
    outcome = map program_name (desktop_values programs_node [ "programs" ]);
    expectation = [
      "hyprland"
      "awww"
      "at-spi2-core"
      "random-wallpaper"
      "brightnessctl"
    ];
  }
  {
    name = "a desktop that states no chord binds no key of the compositor";
    outcome = map (pattern: line_presence pattern default_text) [
      "hl[.]bind.*"
      "hl[.]define_submap.*"
    ];
    expectation = [
      false
      false
    ];
  }
  {
    name = "every chord of the compositor binds its action with its repetition";
    outcome = map (line: literal_presence line chord_text) [
      "hl.bind(\"SUPER + Q\", hl.dsp.window.close())"
      "hl.bind(\"SUPER + H\", hl.dsp.focus({ direction = \"left\" }), { repeating = true })"
      "hl.bind(\"SUPER + 1\", hl.dsp.focus({ workspace = 1 }))"
      "hl.bind(\"SUPER + 2\", hl.dsp.focus({ workspace = 2 }))"
      "hl.bind(\"SUPER + mouse_down\", hl.dsp.focus({ workspace = \"e+1\" }))"
      "hl.bind(\"ALT + mouse:272\", hl.dsp.window.drag(), { mouse = true })"
      (
        "hl.bind(\"SUPER + SHIFT + L\", hl.dsp.window.resize({ x = 10, y = 0, relative = true }),"
        + " { repeating = true })"
      )
      "hl.bind(\"SUPER + SHIFT + Q\", hl.dsp.submap(\"passthru\"))"
      "hl.define_submap(\"passthru\", \"reset\", function()"
      "  hl.bind(\"SUPER + SHIFT + Q\", hl.dsp.submap(\"reset\"))"
    ];
    expectation = map (_: true) (lib.range 1 10);
  }
  {
    name = "a chord of the resizing without an increment of the resizing is an error";
    outcome = error_variants { desktop = incrementless_node; };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a key binding of the chord of a compositor action is a collision";
    outcome = error_variants { desktop = colliding_node; };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a desktop that states no layout leaves every value to hyprland";
    outcome = compositor_presence default_text;
    expectation = false;
  }
  {
    name = "the layout, the decoration, the focus and the wake of the display reach hyprland";
    outcome = map (line: literal_presence line layout_text) [
      "hl.config({ general = { layout = \"master\" } })"
      "hl.config({ general = { gaps_in = 6 } })"
      "hl.config({ general = { gaps_out = 12 } })"
      "hl.config({ general = { border_size = 2 } })"
      "hl.config({ decoration = { rounding = 4 } })"
      "hl.config({ input = { follow_mouse = 0 } })"
      "hl.config({ misc = { key_press_enables_dpms = true } })"
      "hl.config({ misc = { mouse_move_enables_dpms = true } })"
    ];
    expectation = map (_: true) (lib.range 1 8);
  }
  {
    name = "the blur, the branding, the news, the cycles and the swallowing reach hyprland";
    outcome = map (line: literal_presence line hyprland_text) [
      "hl.config({ decoration = { blur = { enabled = true } } })"
      "hl.config({ decoration = { blur = { passes = 2 } } })"
      "hl.config({ decoration = { blur = { size = 4 } } })"
      "hl.config({ decoration = { blur = { noise = 0.02 } } })"
      "hl.config({ decoration = { blur = { contrast = 0.9 } } })"
      "hl.config({ decoration = { blur = { brightness = 0.9 } } })"
      "hl.config({ decoration = { blur = { vibrancy = 0.2 } } })"
      "hl.config({ decoration = { blur = { vibrancy_darkness = 0.1 } } })"
      "hl.config({ decoration = { blur = { special = false } } })"
      "hl.config({ misc = { disable_hyprland_logo = true } })"
      "hl.config({ misc = { disable_splash_rendering = true } })"
      "hl.config({ ecosystem = { no_update_news = true } })"
      "hl.config({ binds = { allow_workspace_cycles = true } })"
      "hl.config({ misc = { enable_swallow = true } })"
      "hl.config({ misc = { swallow_regex = \"^(kitty)$\" } })"
      "hl.monitor({ output = \"\", mode = \"highrr\", position = \"auto\", scale = 1 })"
    ];
    expectation = map (_: true) (lib.range 1 16);
  }
  {
    name = "the gradient of the active border turns by its angle, none by default";
    outcome = {
      stated = line_presence ".*active_border.*angle = 45 [}].*" hyprland_text;
      default = line_presence ".*active_border.*angle = 0 [}].*" (
        extension_text theme
      );
    };
    expectation = {
      stated = true;
      default = true;
    };
  }
  {
    name = "hyprland states no rule for every other output by default";
    outcome = line_presence "hl[.]monitor.*" default_text;
    expectation = false;
  }
  {
    name =
      "opening the lid restores its display in the placement of the lid, or in its"
      + " preferred mode";
    outcome = map restoration_rule [
      lid_node
      restoration_node
    ];
    expectation = [
      [
        "hl.monitor({ output = \"eDP-1\", mode = \"preferred\", position = \"auto\" }"
      ]
      [
        "hl.monitor({ output = \"eDP-1\", mode = \"preferred\", position = \"0x0\", scale = 1 }"
      ]
    ];
  }
  {
    name = "the wallpapers rotate in the interval of their rotation, and show once without one";
    outcome = {
      rotation = line_presence "  hl[.]exec_cmd[(]\"wallpaper\"[)]" (
        desktop_text rotation_node
      );
      single = line_presence "  hl[.]exec_cmd[(]\"random-wallpaper\"[)]" default_text;
      interval = match ".*sleep 3600[.]000\n.*" rotation_text != null;
    };
    expectation = {
      rotation = true;
      single = true;
      interval = true;
    };
  }
  {
    name = "a desktop needs no sound of its account";
    outcome = error_variants {
      desktop = default_node;
      extension.session = soundless_session;
    };
    expectation = [ ];
  }
  {
    name = "hyprland without the directories of its account assembles";
    outcome = error_variants {
      desktop = default_node;
      extension.applications = { };
    };
    expectation = [ ];
  }
  {
    name = "hyprland without the directories of its account shows no wallpaper";
    outcome = {
      programs = map program_name (
        values {
          desktop = default_node;
          extension.applications = { };
        } [ "programs" ]
      );
      daemon = line_presence ".*awww-daemon.*" (extension_text {
        applications = { };
      });
    };
    expectation = {
      programs = [
        "hyprland"
        "at-spi2-core"
      ];
      daemon = false;
    };
  }
  {
    name = "hyprland states to the authorization that its account needs the graphics";
    outcome = map need_summary authorization_needs;
    expectation = [
      {
        principal = {
          variant = "account";
          name = "alice";
        };
        role_key = "flavors.(flavor).session.desktop";
        actions = [ "use" ];
        resource_name = "graphics";
      }
    ];
  }
  {
    name = "a desktop whose users have the use of the graphics yields no error";
    outcome = (desktop_instance { desktop = default_node; }).errors;
    expectation = [ ];
  }
  {
    name = "a desktop whose users lack the use of the graphics is a grant absence";
    outcome = security_errors grantless_security;
    expectation = [
      (grant_absence "alice")
      (grant_absence "bob")
    ];
  }
  {
    name = "a desktop in a flavor without an authorization is an error at its realization";
    outcome =
      let
        session_error = stated_error: elem "session" stated_error.path;
        error_summary = stated_error: { inherit (stated_error) variant path; };
        stated_errors = security_errors authorizationless_security;
      in
      map error_summary (filter session_error stated_errors);
    expectation =
      let
        unread_error = path: {
          variant = "type_mismatch";
          path = path ++ [
            "realization"
            "authorization"
          ];
        };
        desktop_path = user: [
          "preferences"
          user
          "flavors"
          "console"
          "session"
          "desktop"
        ];
      in
      map unread_error [
        [
          "flavors"
          "console"
          "session"
          "login"
        ]
        (desktop_path "alice")
        (desktop_path "bob")
      ];
  }
  {
    name = "a desktop whose roles offer no window rule states the rules of its node alone";
    outcome = match ".*org[.]example.*" (desktop_text (rule_node window_rule));
    expectation = null;
  }
  {
    name =
      "the swallowing names the class of the window of the default terminal, a stated class"
      + " wins over it, and its absence swallows nothing";
    outcome = {
      terminal = line_presence (swallow_pattern "\\^[(]kitty[)]\\$") (
        swallowing_text { } "kitty"
      );
      stated = line_presence (swallow_pattern "\\^[(]foot[)]\\$") (
        swallowing_text { class = "^(foot)$"; } "kitty"
      );
      absence = line_presence ".*swallow.*" (swallowing_text null "kitty");
      default = line_presence ".*swallow.*" (desktop_text default_node);
    };
    expectation = {
      terminal = true;
      stated = true;
      absence = false;
      default = false;
    };
  }
  {
    name = "a swallowing without a class and without a terminal that names its window is an error";
    outcome = swallowing_errors { };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name =
      "the palette colors the shadow, the background and the groups, and an exception of the"
      + " node replaces its shadow";
    outcome = {
      shadow = line_presence ".*[[]\"color\"[]] = rgb[(]\"#181926\"[)]" (
        extension_text theme
      );
      background = line_presence ".*background_color.*rgb[(]\"#24273a\"[)]" (
        extension_text theme
      );
      group_text = line_presence ".*text_color.*rgb[(]\"#cad3f5\"[)].*" (
        extension_text theme
      );
      exception =
        line_presence ".*[[]\"color\"[]] = rgb[(]\"#1a1a1aee\"[)]"
          (configuration_text {
            desktop = shadow_node;
            extension = theme;
          });
      themeless = line_presence ".*background_color.*" default_text;
    };
    expectation = {
      shadow = true;
      background = true;
      group_text = true;
      exception = true;
      themeless = false;
    };
  }
  {
    name =
      "the text font names the font of hyprland and of its group bar, an exception wins over"
      + " it, and its absence or no font leaves the font of hyprland";
    outcome = {
      font = font_family (font_text default_node);
      size = line_presence ".*groupbar = [{] font_size = 12 [}].*" (
        font_text default_node
      );
      exception = font_family (
        font_text (desktop_node {
          appearance.fonts.text.family = "Sans";
        })
      );
      absence = font_family (
        font_text (desktop_node {
          appearance.fonts.text = null;
        })
      );
      fontless = font_family default_text;
    };
    expectation = {
      font = "Iosevka Nerd Font";
      size = true;
      exception = "Sans";
      absence = null;
      fontless = null;
    };
  }
  {
    name = "an exception of the text font without a text font is a concern absence";
    outcome = error_variants {
      desktop = desktop_node { appearance.fonts.text.family = "Sans"; };
    };
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name =
      "an exception of the keyboard wins over the keyboard, and its absence leaves the keyboard"
      + " to hyprland";
    outcome = {
      layout = line_presence "    [[]\"kb_layout\"[]] = \"us\"," (input_text {
        keyboard.layout = "us";
      });
      absence = line_presence ".*kb_layout.*" (input_text {
        keyboard = null;
      });
    };
    expectation = {
      layout = true;
      absence = false;
    };
  }
  {
    name =
      "the absence of the theme, the cursor or the pointer in the exception of the node leaves"
      + " each to hyprland";
    outcome = {
      theme = line_presence ".*active_border.*" (configuration_text {
        desktop = desktop_node { appearance.theme = null; };
        extension = theme;
      });
      cursor = line_presence ".*setcursor.*" (configuration_text {
        desktop = desktop_node { appearance.cursor = null; };
        extension = cursor;
      });
      pointer =
        line_presence ".*(natural_scroll|accel_profile).*"
          (configuration_text {
            desktop = desktop_node { input.pointer = null; };
            extension = pointer {
              acceleration = "flat_profile";
              natural_scrolling = true;
            };
          });
    };
    expectation = {
      theme = false;
      cursor = false;
      pointer = false;
    };
  }
  {
    name = "an exception of the pointer without a pointer is a concern absence";
    outcome = error_variants {
      desktop = desktop_node { input.pointer.natural_scrolling = true; };
    };
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name =
      "the interface of hyprland names the commands that switch the displays off and on, and the"
      + " lid switches the display off through it without a lock screen";
    outcome =
      let
        inherit (default_instance.interface) display;
        lid_text = program_text "lidhandle" lid_node { };
        command_presence =
          command: replaceStrings [ command ] [ "" ] lid_text != lid_text;
      in
      {
        power =
          map
            (match ".*/bin/hyprctl dispatch 'hl[.]dsp[.]dpms[(][{] action = \"(on|off)\" [}][)]'")
            [
              display.power.deactivation
              display.power.activation
            ];
        lid = command_presence display.power.deactivation;
      };
    expectation = {
      power = [
        [ "off" ]
        [ "on" ]
      ];
      lid = true;
    };
  }
  {
    name = "a desktop without a keyboard is an error of its need";
    outcome = error_variants {
      desktop = default_node;
      extension.input = { };
    };
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
  {
    name = "hyprland reads the directories of the account for its wallpapers as an option";
    outcome = {
      inherit (hyprland.dependencies.directories) variant;
      key = hyprland.dependencies.directories.element.port.key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
  {
    name =
      "hyprland offers the check of a machine the probe of its session, which the others"
      + " await, and the probe of the wallpaper only where a collection of wallpapers is stated";
    outcome = {
      plain = map (stated_probe: {
        inherit (stated_probe) name readiness;
      }) (desktop_values default_node [ "probes" ]);
      terminal = map (stated_probe: stated_probe.expectation) (
        values {
          desktop = default_node;
          alice.applications.terminal.adapter = [ "kitty" ];
        } [ "probes" ]
      );
      collection = map (stated_probe: stated_probe.name) (
        desktop_values collection_node [ "probes" ]
      );
    };
    expectation = {
      plain = [
        {
          name = "session";
          readiness = true;
        }
      ];
      terminal = [
        "hyprland running for alice"
        "kitty running for alice"
      ];
      collection = [
        "session"
        "wallpaper"
      ];
    };
  }
  {
    name = "the probe of the session finds hyprland by its name and by the name of its wrapper";
    outcome =
      let
        session_probe = head (desktop_values default_node [ "probes" ]);
        pattern = (head session_probe.invocation.arguments).text;
      in
      map (command: match pattern command != null) [
        "Hyprland"
        ".Hyprland-wrapp"
        "hyprland"
        "start-hyprland"
      ];
    expectation = [
      true
      true
      false
      false
    ];
  }
]
