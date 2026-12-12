{ cymenixos, platform, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    mapAttrs
    match
    removeAttrs
    ;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
  inherit (cymenixos.packages) lib writeText;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  hyprland = cymenixos.tree.nodes."flavors/session/desktop".adapters.hyprland;
  desktop_node = node_settings: { adapter = "hyprland"; } // node_settings;
  default_node = desktop_node { };
  rule_node = rule: desktop_node { adapters.hyprland.window_rules = [ rule ]; };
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
    contribution.values path (desktop_instance arguments).contributions;
  desktop_values = desktop: values { inherit desktop; };
  entry_path = entry: entry.path;
  inherit (fixture) program_name;
  configuration_path = ".config/hypr/hyprland.lua";
  configuration_source =
    arguments:
    let
      inherit (desktop_instance arguments) contributions;
    in
    fixture.file_source configuration_path contributions;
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
        value = desktop.adapters.hyprland or { };
      };
      outcome = text_hyprland.implementation {
        inherit node settings;
        dependencies = mapAttrs dependency dependency_keys;
        contributions = [ ];
        entries = {
          user = "alice";
          flavor = "console";
        };
      };
    in
    fixture.file_source configuration_path (fixture.implementation_values outcome);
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
      inherit (desktop_instance { desktop = default_node; }) records;
      authorization_key = "flavors.(flavor).security.authorization";
    in
    (fixture.receiver_work authorization_key records).needs;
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
  filled_settings = filling {
    type = hyprland.settings;
    value = { };
  };
  window_rule = {
    class = "kitty";
  };
  filled_rule = filling {
    type = hyprland.settings.fields.window_rules.type.element;
    value = window_rule;
  };
  rule_errors = rule: settings_errors { window_rules = [ rule ]; };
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
  rotation_text = program_text "wallpaper" default_node { };
  wallpaper_presence =
    pattern: match pattern (wallpaper_text default_node { }) != null;
  wallpaper_directory =
    extension:
    match ".*wallpapers=\"[$]HOME/([^\"]*)\".*" (
      wallpaper_text default_node extension
    );
  collection_node = desktop_node {
    wallpapers = {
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
  natural_pointer = pointer { scrolling = "natural_scrolling"; };
  traditional_pointer = pointer { scrolling = "traditional_scrolling"; };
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
    adapters.hyprland.monitors = [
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
        mode = "1920x1080@60";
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
    "mode = \"1920x1080@60\""
    "position = \"auto\""
    "scale = 1 [}][)]"
  ];
  rendering_pattern = "hl.config[(][{] render = [{] direct_scanout = 0.*";
  floating_rule_pattern = concatStringsSep "" [
    "hl.window_rule[(][{] match = [{] class = \"kitty\" [}]"
    ", float = true [}][)]"
  ];
  start_node = desktop_node { start_commands = [ "true" ]; };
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
    ];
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
      "hyprland installs hyprctl and the programs of its wallpapers, its light and its"
      + " clipboard";
    outcome = map program_name (desktop_values default_node [ "programs" ]);
    expectation = [
      "hyprland"
      "brightnessctl"
      "hyprsunset"
      "awww"
      "wl-clipboard"
      "at-spi2-core"
      "random-wallpaper"
      "wallpaper"
    ];
  }
  {
    name = "hyprland sets no variable of the session of its user";
    outcome = fixture.session_variables default_instance.contributions;
    expectation = [ ];
  }
  {
    name = "the interface of hyprland names the entry of its session and its protocol";
    outcome = {
      inherit (default_instance.interface.application) desktop_entry media_types;
      inherit (default_instance.interface) display_protocol;
    };
    expectation = {
      desktop_entry = "hyprland.desktop";
      media_types = [ ];
      display_protocol = "wayland";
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
    name = "hyprland has no window rule by default";
    outcome = filled_settings.window_rules;
    expectation = [ ];
  }
  {
    name = "a window rule tiles and does not center by default";
    outcome = {
      inherit (filled_rule) arrangement position opacity;
    };
    expectation = {
      arrangement = "tiled_window";
      position = "free_position";
      opacity = null;
    };
  }
  {
    name = "the position of a window rule is a free or a centered position";
    outcome = rule_errors (window_rule // { position = "middle"; });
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
      "brightnessctl"
      "hyprsunset"
      "awww"
      "wl-clipboard"
      "at-spi2-core"
      "random-wallpaper"
      "wallpaper"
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
    name = "a desktop needs no sound of its person";
    outcome = error_variants {
      desktop = default_node;
      extension.session = soundless_session;
    };
    expectation = [ ];
  }
  {
    name = "a desktop without the directories of its person is an error of its need";
    outcome = error_variants {
      desktop = default_node;
      extension.applications = { };
    };
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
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
    name = "a desktop in a flavor without an authorization is a delivery absence";
    outcome = map error_variant (security_errors authorizationless_security);
    expectation = [
      "delivery_absence"
      "delivery_absence"
      "delivery_absence"
      "delivery_absence"
    ];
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
]
