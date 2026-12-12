{ cymenixos, ... }:
let
  inherit (builtins)
    any
    concatStringsSep
    filter
    groupBy
    lessThan
    sort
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
    attrNames
    defaultTo
    length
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
  image_extensions = [
    "bmp"
    "gif"
    "jpeg"
    "jpg"
    "png"
    "pnm"
    "tga"
    "tif"
    "tiff"
    "webp"
  ];
  image_name = extension: "-iname '*.${extension}'";
  image_names = concatStringsSep " -o " (map image_name image_extensions);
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
        attempts=0
        until awww query > /dev/null; do
          attempts=$((attempts + 1))
          if [ "$attempts" -ge 100 ]; then
            echo "error: random-wallpaper: awww-daemon not ready after 10s" >&2
            exit 1
          fi
          sleep 0.1
        done
        candidates="$(find "$wallpapers" ${collection} -mindepth 1 -maxdepth 1 \
          \( -type f -o -type l \) \( ${image_names} \) \
          -printf '%p\n' | shuf)"
        while IFS= read -r wallpaper; do
          if [ -z "$wallpaper" ]; then
            continue
          fi
          ln --symbolic --force "$wallpaper" "$wallpapers/random"
          if awww img "$wallpapers/random"; then
            echo "random-wallpaper: set $wallpaper"
            exit 0
          fi
          echo "error: random-wallpaper: $wallpaper not shown" >&2
        done <<< "$candidates"
        if [ -n "$candidates" ]; then
          echo "error: random-wallpaper: no wallpaper shown" >&2
          exit 1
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
          if ! random-wallpaper; then
            echo "error: wallpaper: random-wallpaper exited with an error" >&2
          fi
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
  high_range = structure "hyprland high range" {
    bit_depth = field type.integer { default = 10; };
    standard_transfer = field type.text { default = "gamma22"; };
    standard_minimal_luminance = field type.text { };
    standard_maximal_luminance = field type.integer { };
    standard_saturation = field type.text { default = "1.0"; };
  };
  monitor = structure "hyprland monitor" {
    output = field type.text { };
    mode = field type.text { default = "highrr"; };
    position = field type.text { default = "auto"; };
    scale = field type.text { default = "1"; };
    high_range = field (type.option high_range) { default = null; };
  };
  high_range_properties =
    range:
    optionals (range != null) [
      "cm = \"hdr\""
      "bitdepth = ${toString range.bit_depth}"
      "sdr_eotf = ${lua_text range.standard_transfer}"
      "sdr_min_luminance = ${range.standard_minimal_luminance}"
      "sdr_max_luminance = ${toString range.standard_maximal_luminance}"
      "sdrsaturation = ${range.standard_saturation}"
    ];
  monitor_line =
    stated:
    let
      properties = [
        "output = ${lua_text stated.output}"
        "mode = ${lua_text stated.mode}"
        "position = ${lua_text stated.position}"
        "scale = ${stated.scale}"
      ]
      ++ high_range_properties stated.high_range;
    in
    "hl.monitor({ ${concatStringsSep ", " properties} })";
  high_range_presence = stated: stated.high_range != null;
  high_range_rendering = concatStringsSep ", " [
    "direct_scanout = 0"
    "cm_auto_hdr = 0"
    "keep_unmodified_copy = 1"
    "cm_sdr_eotf = \"gamma22force\""
  ];
  monitor_text =
    monitors:
    let
      rendering_line = "hl.config({ render = { ${high_range_rendering} } })";
      rendering_lines = optional (any high_range_presence monitors) rendering_line;
    in
    concatStringsSep "\n" (rendering_lines ++ map monitor_line monitors);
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
  chord_text =
    binding:
    let
      inherit (binding) chord;
      modifiers = sort lessThan chord.modifiers;
    in
    concatStringsSep " + " (modifiers ++ [ (lib.toUpper chord.key) ]);
  collision_error =
    chord:
    cymenixos.error.mismatch.type {
      path = [ "key_bindings" ];
      expectation = "one binding for each chord, since Hyprland runs every binding of a chord";
      finding = "several bindings of ${chord}";
    };
  collision_errors =
    bindings:
    let
      chord_groups = groupBy chord_text bindings;
      collision_presence = chord: length chord_groups.${chord} > 1;
    in
    map collision_error (filter collision_presence (attrNames chord_groups));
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
    "@monitors@"
    "@random_wallpaper@"
    "@key_bindings@"
  ];
  hypr_file = name: source: {
    path = ".config/hypr/${name}";
    inherit source;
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
    monitors = list_field monitor;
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
        (monitor_text settings.monitors)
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
        package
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
      ];
    in
    {
      errors =
        cursor_concern.errors ++ theme_concern.errors ++ collision_errors bindings;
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
