{ cymenixos, platform, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    match
    readFile
    removeAttrs
    ;
  inherit (cymenixos)
    contribution
    filling
    type
    ;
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
  configuration_source =
    arguments:
    let
      files = values arguments [ "files" ];
      configuration_presence = file: file.path == ".config/hypr/hyprland.lua";
    in
    (head (filter configuration_presence files)).source;
  desktop_source = desktop: configuration_source { inherit desktop; };
  extension_source =
    extension:
    configuration_source {
      desktop = default_node;
      inherit extension;
    };
  line_presence =
    pattern: source: match "(.*\n)?${pattern}\n.*" (readFile source) != null;
  default_source = desktop_source default_node;
  translucent_node = desktop_node {
    appearance.theme.palette = {
      accent = "#33ccffee";
      highlight = "#00ff99ee";
      border = "#595959aa";
    };
  };
  translucent_source = configuration_source {
    desktop = translucent_node;
    extension = theme;
  };
  translucent_presence = source_presence translucent_source;
  active_translucent_pattern = concatStringsSep ", " [
    ".*active_border.*rgb[(]\"#33ccffee\"[)]"
    "rgb[(]\"#00ff99ee\"[)].*"
  ];
  source_presence = source: pattern: line_presence pattern source;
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
  wallpaper_text =
    desktop: extension:
    let
      programs = values { inherit desktop extension; } [ "programs" ];
      wallpaper_presence = program: program.name == "random-wallpaper";
    in
    (head (filter wallpaper_presence programs)).text;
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
in
[
  {
    name = "hyprland places its configuration, its language server file and its portals";
    outcome = map entry_path (desktop_values default_node [ "files" ]);
    expectation = [
      ".config/hypr/hyprland.lua"
      ".config/hypr/.luarc.json"
      ".config/xdg-desktop-portal/hyprland-portals.conf"
      ".config/xdg-desktop-portal/portals.conf"
    ];
  }
  {
    name = "hyprland installs the programs of its wallpapers, its light and its clipboard";
    outcome = map program_name (desktop_values default_node [ "programs" ]);
    expectation = [
      "brightnessctl"
      "hyprsunset"
      "awww"
      "wl-clipboard"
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
      "brightnessctl"
      "hyprsunset"
      "awww"
      "wl-clipboard"
      "random-wallpaper"
      "wallpaper"
      "lidhandle"
    ];
  }
  {
    name = "the display of the lid binds the switch of the lid also while locked";
    outcome = line_presence (
      "hl.bind[(]\"switch:on:Lid Switch\", "
      + "hl.dsp.exec_cmd[(]\"lidhandle on\"[)], [{] locked = true [}][)]"
    ) (desktop_source lid_node);
    expectation = true;
  }
  {
    name = "the keyboard of the flavor is the input of hyprland";
    outcome = map (source_presence default_source) [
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
        source = extension_source (keyboard {
          layout = "us";
          variant = "nodeadkeys";
          options = [ "ctrl:nocaps" ];
        });
      in
      map (source_presence source) [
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
        source = extension_source (keyboard {
          repetition = {
            delay = 300;
            rate = 50;
          };
        });
      in
      map (source_presence source) [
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
      extension_source (pointer {
        acceleration = "flat_profile";
      })
    );
    expectation = true;
  }
  {
    name = "the direction of scrolling is natural or traditional";
    outcome = {
      natural = line_presence "    [[]\"natural_scroll\"[]] = true," (
        extension_source (pointer {
          scrolling = "natural_scrolling";
        })
      );
      traditional = line_presence "    [[]\"natural_scroll\"[]] = false," (
        extension_source (pointer {
          scrolling = "traditional_scrolling";
        })
      );
    };
    expectation = {
      natural = true;
      traditional = true;
    };
  }
  {
    name = "a pointer that states nothing states no scrolling";
    outcome = line_presence ".*natural_scroll.*" (extension_source (pointer { }));
    expectation = false;
  }
  {
    name = "the cursor of the appearance is set by its name and its size";
    outcome = line_presence ".*/bin/hyprctl setcursor Bibata-Modern-Classic 16\"[)]" (
      extension_source cursor
    );
    expectation = true;
  }
  {
    name = "an exception of the size of the cursor wins over the cursor";
    outcome =
      line_presence ".*/bin/hyprctl setcursor Bibata-Modern-Classic 48\"[)]"
        (configuration_source {
          desktop = large_cursor_node;
          extension = cursor;
        });
    expectation = true;
  }
  {
    name = "hyprland sets no variable of the cursor, which the cursor owns";
    outcome = line_presence ".*XCURSOR.*" (extension_source cursor);
    expectation = false;
  }
  {
    name = "the palette of the theme colors the borders of the windows";
    outcome = {
      active = line_presence ".*active_border.*rgb[(]\"#8aadf4\"[)], rgb[(]\"#f4dbd6\"[)].*" (
        extension_source theme
      );
      inactive = line_presence ".*inactive_border.*rgb[(]\"#494d64\"[)]" (
        extension_source theme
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
    outcome = line_presence ".*active_border.*" default_source;
    expectation = false;
  }
  {
    name = "a window rule matches its class";
    outcome = line_presence "hl.window_rule[(][{] match = [{] class = \"kitty\" [}] [}][)]" (
      desktop_source (rule_node window_rule)
    );
    expectation = true;
  }
  {
    name = "a floating window floats";
    outcome =
      line_presence
        "hl.window_rule[(][{] match = [{] class = \"kitty\" [}], float = true [}][)]"
        (
          desktop_source (rule_node (window_rule // { arrangement = "floating_window"; }))
        );
    expectation = true;
  }
  {
    name = "a key binding of the desktop is a binding of hyprland";
    outcome = line_presence "hl.bind[(]\"F12\", hl.dsp.exec_cmd[(]\"true\"[)][)]" (
      desktop_source binding_node
    );
    expectation = true;
  }
  {
    name = "a start command of the desktop runs at the start of hyprland";
    outcome = line_presence "  hl.exec_cmd[(]\"true\"[)]" (
      desktop_source (desktop_node {
        start_commands = [ "true" ];
      })
    );
    expectation = true;
  }
  {
    name = "the layout of the keyboard of alice wins over that of the flavor";
    outcome =
      line_presence "    [[]\"kb_layout\"[]] = \"us\","
        (configuration_source {
          desktop = default_node;
          alice.input.keyboard.layout = "us";
        });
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
