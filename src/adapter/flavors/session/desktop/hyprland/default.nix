{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    at-spi2-core
    awww
    brightnessctl
    coreutils
    findutils
    gnugrep
    hyprsunset
    lib
    wl-clipboard
    writeShellApplication
    writeText
    ;
  inherit (lib)
    defaultTo
    optional
    optionals
    optionalString
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    permission
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors.session) desktop;
  graphics_need =
    account_name:
    permission.need {
      principal = permission.principal.account account_name;
      role_key = desktop.key;
      resource = permission.resources.graphics;
      actions = [ "use" ];
    };
  lua_text = toJSON;
  input_line = name: value: "    [${lua_text name}] = ${value},\n";
  acceleration_profiles = {
    flat_profile = "flat";
    adaptive_profile = "adaptive";
  };
  colors_template = readFile ./foreign_code/colors.lua;
  arrangements = type.enumeration [
    "tiled_window"
    "floating_window"
  ];
  positions = type.enumeration [
    "free_position"
    "centered_position"
  ];
  window_rule = structure "hyprland window rule" {
    class = field type.text { };
    arrangement = field arrangements { default = "tiled_window"; };
    position = field positions { default = "free_position"; };
    opacity = field (type.option type.text) { default = null; };
  };
  wallpaper_program =
    wallpaper_directory: collection:
    writeShellApplication {
      name = "random-wallpaper";
      runtimeInputs = [
        awww
        coreutils
        findutils
      ];
      text = ''
        wallpapers="$HOME/${wallpaper_directory}"
        mkdir --parents "$wallpapers"
        until awww query > /dev/null; do
          sleep 0.1
        done
        wallpaper="$(find "$wallpapers" ${collection} -mindepth 1 -maxdepth 1 \
          -not -name random -not -name README.md \( -type f -o -type l \) -printf '%p\n' |
          shuf --head-count 1)"
        if [ -n "$wallpaper" ]; then
          ln --symbolic --force "$wallpaper" "$wallpapers/random"
          awww img "$wallpapers/random"
          echo "random-wallpaper: set $wallpaper"
        fi
      '';
    };
  rotation_program =
    random_wallpaper:
    writeShellApplication {
      name = "wallpaper";
      runtimeInputs = [
        random_wallpaper
        coreutils
      ];
      text = ''
        while true; do
          random-wallpaper
          sleep 3600
        done
      '';
    };
  lid_binding = state: {
    chord = {
      modifiers = [ ];
      key = "switch:${state}:Lid Switch";
    };
    command = "lidhandle ${state}";
    repetition = "single_activation";
    validity = "lock_inclusion";
  };
  rule_properties =
    rule:
    optional (rule.arrangement == "floating_window") ", float = true"
    ++ optional (rule.position == "centered_position") ", center = true"
    ++ optional (rule.opacity != null) ", opacity = ${rule.opacity}";
  rule_line =
    rule:
    let
      match = "match = { class = ${lua_text rule.class} }";
      properties = concatStringsSep "" (rule_properties rule);
    in
    "hl.window_rule({ ${match}${properties} })";
  binding_flags =
    binding:
    optional (binding.repetition == "repeated_activation") "repeating = true"
    ++ optional (binding.validity == "lock_inclusion") "locked = true";
  binding_line =
    binding:
    let
      key_names = binding.chord.modifiers ++ [ binding.chord.key ];
      keys = concatStringsSep " + " key_names;
      flags = binding_flags binding;
      flag_text = optionalString (
        flags != [ ]
      ) ", { ${concatStringsSep ", " flags} }";
      command = "hl.dsp.exec_cmd(${lua_text binding.command})";
    in
    "hl.bind(${lua_text keys}, ${command}${flag_text})";
  start_line = command: "  hl.exec_cmd(${lua_text command})";
  default_start_commands = [
    "${awww}/bin/awww-daemon"
    "wallpaper"
  ];
  template = readFile ./foreign_code/hyprland.lua;
  placeholders = [
    "@graphical_session_program@"
    "@keyboard_layout@"
    "@keyboard_options@"
    "@keyboard_variant@"
    "@pointer_acceleration@"
    "@keyboard_repetition@"
    "@pointer_scrolling@"
    "@touchpad_scrolling@"
    "@colors@"
    "@start_commands@"
    "@window_rules@"
    "@random_wallpaper@"
    "@key_bindings@"
  ];
  hypr_file = name: source: {
    path = ".config/hypr/${name}";
    inherit source;
  };
  portal_file = name: {
    path = ".config/xdg-desktop-portal/${name}";
    source = "${./foreign_code + "/${name}"}";
  };
in
adapter {
  port = desktop;
  name = "hyprland";
  receivers = [
    ports.preferences
    ports.flavors.security.authorization
  ];
  settings = structure "hyprland" {
    package = field type.derivation { default = packages.hyprland; };
    window_rules = list_field window_rule;
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      contributions,
      entries,
      ...
    }:
    let
      inherit (settings) package;
      account_need = graphics_need entries.user;
      inherit (dependencies)
        lock
        directories
        keyboard
        pointer
        ;
      cursor_concern = cymenixos.concern {
        port = ports.flavors.appearance.cursor;
        interface = dependencies.cursor;
        exception = node.appearance.cursor;
        path = [
          "appearance"
          "cursor"
        ];
      };
      cursor = cursor_concern.value;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      colors = optionalString (theme != null) (
        cymenixos.appearance.palette_text theme.palette colors_template
      );
      keyboard_options = concatStringsSep "," keyboard.options;
      keyboard_variant = defaultTo "" keyboard.variant;
      inherit (keyboard) repetition;
      keyboard_repetition = optionalString (repetition != null) (
        input_line "repeat_delay" (toString repetition.delay)
        + input_line "repeat_rate" (toString repetition.rate)
      );
      acceleration = pointer.acceleration or null;
      acceleration_profile = lua_text acceleration_profiles.${acceleration};
      pointer_acceleration = optionalString (acceleration != null) (
        input_line "accel_profile" acceleration_profile
      );
      scrolling = pointer.scrolling or null;
      natural_scrolling = lua_text (scrolling == "natural_scrolling");
      scrolling_presence = scrolling != null;
      pointer_scrolling = optionalString scrolling_presence (
        input_line "natural_scroll" natural_scrolling
      );
      touchpad_scrolling = optionalString scrolling_presence (
        "  " + input_line "natural_scroll" natural_scrolling
      );
      cursor_commands = optional (cursor != null) (
        concatStringsSep " " [
          hyprctl
          "setcursor"
          cursor.name
          (toString cursor.size)
        ]
      );
      lid_monitor = node.lid.display;
      wallpaper_directory = directories.paths.wallpapers;
      wallpaper_collection =
        if node.wallpapers == null then "" else "${node.wallpapers}";
      random_wallpaper = wallpaper_program wallpaper_directory wallpaper_collection;
      wallpaper_rotation = rotation_program random_wallpaper;
      hyprctl = "${package}/bin/hyprctl";
      display_off = "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"off\" })'";
      lock_command = lock.command or display_off;
      lid_program =
        monitor:
        let
          inactive_monitor = concatStringsSep ", " [
            "output = \"${monitor}\""
            "disabled = true"
          ];
          active_monitor = concatStringsSep ", " [
            "output = \"${monitor}\""
            "mode = \"preferred\""
            "position = \"0x0\""
            "scale = 1"
          ];
        in
        writeShellApplication {
          name = "lidhandle";
          runtimeInputs = [ gnugrep ];
          text = ''
            state="$1"
            monitor_count="$(${hyprctl} monitors | grep --count '^Monitor')"
            if [ "$state" = "on" ]; then
              if [ "$monitor_count" = 1 ]; then
                ${lock_command}
              else
                ${hyprctl} eval 'hl.monitor({ ${inactive_monitor} })'
              fi
            else
              ${hyprctl} eval 'hl.monitor({ ${active_monitor} })'
            fi
          '';
        };
      lid_presence = lid_monitor != null;
      lid_programs = optional lid_presence (lid_program lid_monitor);
      lid_bindings = optionals lid_presence [
        (lid_binding "on")
        (lid_binding "off")
      ];
      contributed_start_commands = contribution.values [
        "start_commands"
      ] contributions;
      start_commands =
        default_start_commands
        ++ cursor_commands
        ++ contributed_start_commands
        ++ node.start_commands;
      start_lines = concatStringsSep "\n" (map start_line start_commands);
      rule_lines = concatStringsSep "\n" (map rule_line settings.window_rules);
      contributed_bindings = contribution.values [ "key_bindings" ] contributions;
      bindings = lid_bindings ++ contributed_bindings ++ node.key_bindings;
      binding_lines = concatStringsSep "\n" (map binding_line bindings);
      replacements = [
        cymenixos.linux.paths.graphical_session_program
        (lua_text keyboard.layout)
        (lua_text keyboard_options)
        (lua_text keyboard_variant)
        pointer_acceleration
        keyboard_repetition
        pointer_scrolling
        touchpad_scrolling
        colors
        start_lines
        rule_lines
        "${random_wallpaper}/bin/random-wallpaper"
        binding_lines
      ];
      configuration = writeText "hyprland.lua" (
        replaceStrings placeholders replacements template
      );
      language_server_configuration = writeText "luarc.json" (toJSON {
        diagnostics.globals = [ "hl" ];
        workspace.library = [ "${package}/share/hypr/stubs" ];
      });
      programs = [
        brightnessctl
        hyprsunset
        awww
        wl-clipboard
        at-spi2-core
        random_wallpaper
        wallpaper_rotation
      ]
      ++ lid_programs;
      files = [
        (hypr_file "hyprland.lua" "${configuration}")
        (hypr_file ".luarc.json" "${language_server_configuration}")
        (portal_file "hyprland-portals.conf")
        (portal_file "portals.conf")
      ];
    in
    {
      errors = cursor_concern.errors ++ theme_concern.errors;
      interface = {
        application = {
          command = "${package}/bin/Hyprland";
          desktop_entry = "hyprland.desktop";
          media_types = [ ];
        };
        display_protocol = "wayland";
      };
      contributions = [
        (contribution ports.preferences { inherit programs files; })
        (contribution ports.flavors.security.authorization {
          needs = [ account_need ];
        })
      ];
    };
}
