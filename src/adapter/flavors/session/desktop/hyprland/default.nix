{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    any
    attrValues
    concatMap
    concatLists
    concatStringsSep
    elem
    filter
    genList
    groupBy
    head
    lessThan
    sort
    substring
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    at-spi2-core
    awww
    coreutils
    findutils
    gnugrep
    lib
    procps
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    attrNames
    defaultTo
    escapeShellArg
    getExe
    elemAt
    fixedWidthNumber
    foldr
    init
    last
    length
    optional
    optionals
    optionalString
    toUpper
    ;
  inherit (cymenixos)
    adapter
    packages
    permission
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (ports.flavors.session) desktop;
  probe = name: program: expectation: {
    inherit name expectation;
    invocation = process.invocation (getExe program) [ process_pattern ];
  };
  process_name = "Hyprland";
  command_length = 15;
  wrapped_name = substring 0 command_length ".${process_name}-wrapped";
  process_pattern = "^(${process_name}|[.]${
    substring 1 command_length wrapped_name
  })$";
  session_probes =
    {
      account,
      terminal_command,
      wallpaper_presence,
    }:
    let
      account_text = escapeShellArg account;
      setpriv_prefix = "setpriv --reuid=${account_text} --regid=${account_text} --init-groups";
      display_socket = ''
        account_identifier=$(id --user ${account_text})
        runtime="/run/user/$account_identifier"
        socket=$(${setpriv_prefix} \
          find "$runtime" -maxdepth 1 -type s -regextype posix-extended \
          -regex '.*/wayland-[0-9]+' -printf '%f\n' | head --lines 1)
      '';
      session_program = writeShellApplication {
        name = "hyprland-session-probe";
        runtimeInputs = [
          coreutils
          procps
        ];
        text = ''
          if ! pgrep --quiet --uid ${account_text} "$1"; then
            processes=$(ps --user ${account_text} --format comm= | sort --unique | tr '\n' ' ')
            echo "probe: no hyprland for ${account}, its processes: $processes"
            exit 1
          fi
        '';
      };
      terminal_program = writeShellApplication {
        name = "hyprland-terminal-probe";
        runtimeInputs = [
          coreutils
          findutils
          procps
          util-linux
        ];
        text = ''
          ${display_socket}
          session_process=$(pgrep --uid ${account_text} --oldest "$1")
          mapfile -d "" variables < "/proc/$session_process/environ"
          terminal_log=$(mktemp)
          cd "$(readlink "/proc/$session_process/cwd")"
          status=0
          ${setpriv_prefix} \
            env --ignore-environment "''${variables[@]}" WAYLAND_DISPLAY="$socket" \
            timeout --foreground --signal KILL 2 ${terminal_command} sh -c "sleep 10" \
            > "$terminal_log" 2>&1 || status=$?
          if [ "$status" != 124 ] && [ "$status" != 137 ]; then
            echo "probe: ${terminal_command} of ${account} exited with status $status:"
            tail --lines 4 "$terminal_log"
            exit 1
          fi
        '';
      };
      wallpaper_program = writeShellApplication {
        name = "hyprland-wallpaper-probe";
        runtimeInputs = [
          awww
          coreutils
          findutils
          gnugrep
          util-linux
        ];
        text = ''
          ${display_socket}
          daemon_socket=$(${setpriv_prefix} \
            find "$runtime" -maxdepth 2 -type s -name "$socket-awww*" -printf '%p\n')
          if [ -z "$daemon_socket" ]; then
            exit 1
          fi
          query_status=0
          answer=$(${setpriv_prefix} \
            env XDG_RUNTIME_DIR="$runtime" WAYLAND_DISPLAY="$socket" awww query 2>&1) ||
            query_status=$?
          if [ "$query_status" != 0 ]; then
            echo "probe: awww of ${account} answered with status $query_status: $answer"
            exit 1
          fi
          if ! grep --quiet "image:" <<< "$answer"; then
            exit 1
          fi
        '';
      };
    in
    [
      (
        probe "session" session_program "hyprland running for ${account}"
        // {
          readiness = true;
        }
      )
    ]
    ++ optional (terminal_command != null) (
      probe "terminal" terminal_program "${terminal_command} running for ${account}"
    )
    ++ optional wallpaper_presence (
      probe "wallpaper" wallpaper_program "wallpaper shown for ${account}"
    );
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
  inherit (cymenixos.selection) default_interface;
  switch_option = option_field type.boolean;
  text_option = option_field type.text;
  integer_option = option_field type.integer;
  vibrancy = structure "hyprland blur vibrancy" {
    level = text_option;
    darkness = text_option;
  };
  blur = structure "hyprland blur" {
    visibility = switch_option;
    passes = integer_option;
    size = integer_option;
    noise = text_option;
    contrast = text_option;
    brightness = text_option;
    vibrancy = field vibrancy { default = { }; };
    special_workspaces = switch_option;
  };
  gradient = structure "hyprland border gradient" {
    angle = field type.integer { default = 0; };
  };
  border = structure "hyprland border" {
    gradient = field gradient { default = { }; };
  };
  decoration = structure "hyprland decoration" {
    blur = field blur { default = { }; };
    border = field border { default = { }; };
  };
  branding = structure "hyprland branding" {
    logo = switch_option;
    splash = switch_option;
  };
  ecosystem = structure "hyprland ecosystem" {
    news = switch_option;
  };
  workspaces = structure "hyprland workspaces" {
    cycling = switch_option;
  };
  swallowing = structure "hyprland swallowing" {
    class = text_option;
  };
  monitor_layout = structure "hyprland monitor layout" {
    mode = field type.text { };
    position = field type.text { };
    scale = field type.text { };
  };
  lid = structure "hyprland lid" {
    restoration = option_field monitor_layout;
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
  seconds_text =
    stated_duration:
    let
      inherit (stated_duration) milliseconds;
      seconds = milliseconds / 1000;
      remainder = milliseconds - seconds * 1000;
    in
    "${toString seconds}.${fixedWidthNumber 3 remainder}";
  rotation_program =
    random_wallpaper: rotation:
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
          sleep ${seconds_text rotation.interval}
        done
      '';
    };
  lid_binding = state: {
    chord = {
      modifiers = [ ];
      key = "switch:${state}:Lid Switch";
    };
    command = "lidhandle ${state}";
    repetition = false;
    lock_validity = true;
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
    mode = field type.text { default = "preferred"; };
    position = field type.text { default = "auto"; };
    scale = field type.text { default = "1"; };
    high_range = field (type.option high_range) { default = null; };
  };
  monitors = structure "hyprland monitors" {
    rules = list_field monitor;
    fallback = option_field monitor_layout;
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
  layout_properties = stated: [
    "output = ${lua_text stated.output}"
    "mode = ${lua_text stated.mode}"
    "position = ${lua_text stated.position}"
    "scale = ${stated.scale}"
  ];
  monitor_rule =
    properties: "hl.monitor({ ${concatStringsSep ", " properties} })";
  monitor_line =
    stated:
    monitor_rule (
      layout_properties stated ++ high_range_properties stated.high_range
    );
  fallback_line =
    fallback:
    monitor_line (
      fallback
      // {
        output = "";
        high_range = null;
      }
    );
  high_range_presence = stated: stated.high_range != null;
  high_range_rendering = concatStringsSep ", " [
    "direct_scanout = 0"
    "cm_auto_hdr = 0"
    "keep_unmodified_copy = 1"
    "cm_sdr_eotf = \"gamma22force\""
  ];
  monitor_text =
    stated_monitors:
    let
      inherit (stated_monitors) rules fallback;
      rendering_line = "hl.config({ render = { ${high_range_rendering} } })";
      rendering_lines = optional (any high_range_presence rules) rendering_line;
      fallback_lines = optional (fallback != null) (fallback_line fallback);
    in
    concatStringsSep "\n" (
      rendering_lines ++ map monitor_line rules ++ fallback_lines
    );
  rule_properties =
    rule:
    optional (rule.arrangement == "floating_window") ", float = true"
    ++ optional rule.centering ", center = true"
    ++ optional (rule.opacity != null) ", opacity = ${rule.opacity}";
  rule_line =
    rule:
    let
      match = "match = { class = ${lua_text rule.class} }";
      properties = concatStringsSep "" (rule_properties rule);
    in
    "hl.window_rule({ ${match}${properties} })";
  chord_text =
    chord:
    let
      modifiers = sort lessThan chord.modifiers;
    in
    concatStringsSep " + " (modifiers ++ [ (toUpper chord.key) ]);
  collision_error =
    chord:
    cymenixos.error.mismatch.type {
      path = [ "key_bindings" ];
      expectation = "one binding for each chord, since Hyprland runs every binding of a chord";
      finding = "several bindings of ${chord}";
    };
  collision_errors =
    chords:
    let
      chord_groups = groupBy chord_text chords;
      collision_presence = chord: length chord_groups.${chord} > 1;
    in
    map collision_error (filter collision_presence (attrNames chord_groups));
  binding_flags =
    binding:
    optional binding.repetition "repeating = true"
    ++ optional binding.lock_validity "locked = true";
  flag_text =
    flags: optionalString (flags != [ ]) ", { ${concatStringsSep ", " flags} }";
  keys_text =
    chord: lua_text (concatStringsSep " + " (chord.modifiers ++ [ chord.key ]));
  binding_line =
    binding:
    let
      command = command_dispatcher binding.command;
      flags = flag_text (binding_flags binding);
    in
    "hl.bind(${keys_text binding.chord}, ${command}${flags})";
  chord_flags = chord: optional chord.repetition "repeating = true";
  chord_line =
    flags: chord: dispatcher:
    "hl.bind(${keys_text chord}, ${dispatcher}${
      flag_text (flags ++ chord_flags chord)
    })";
  chord_entry = chord: dispatcher: { inherit chord dispatcher; };
  chord_presence = chord: chord != null;
  entry_presence = entry: chord_presence entry.chord;
  command_dispatcher = command: "hl.dsp.exec_cmd(${lua_text command})";
  start_line = command: "  hl.exec_cmd(${lua_text command})";
  direction_names = [
    "left"
    "right"
    "up"
    "down"
  ];
  direction_entries =
    directions: dispatcher:
    let
      direction_entry =
        direction: chord_entry directions.${direction} (dispatcher direction);
    in
    map direction_entry direction_names;
  direction_dispatcher =
    dispatcher: direction: "${dispatcher}({ direction = ${lua_text direction} })";
  resizing_offsets = increment: {
    left = "x = ${toString (0 - increment)}, y = 0";
    right = "x = ${toString increment}, y = 0";
    up = "x = 0, y = ${toString (0 - increment)}";
    down = "x = 0, y = ${toString increment}";
  };
  resizing_dispatcher =
    increment: direction:
    "hl.dsp.window.resize({ ${
      (resizing_offsets increment).${direction}
    }, relative = true })";
  neighbour_entries = neighbours: dispatcher: [
    (chord_entry neighbours.previous "${dispatcher}({ workspace = \"e-1\" })")
    (chord_entry neighbours.next "${dispatcher}({ workspace = \"e+1\" })")
  ];
  workspace_entries =
    chords: dispatcher:
    let
      workspace_entry =
        index:
        chord_entry (elemAt chords index) "${dispatcher}({ workspace = ${toString (index + 1)} })";
    in
    genList workspace_entry (length chords);
  scratchpad_dispatcher = concatStringsSep "\n" [
    "function()"
    "  hl.dispatch(hl.dsp.workspace.toggle_special(\"magic\"))"
    "  hl.dispatch(hl.dsp.window.move({ workspace = \"+0\" }))"
    "  hl.dispatch(hl.dsp.workspace.toggle_special(\"magic\"))"
    "  hl.dispatch(hl.dsp.window.move({ workspace = \"special:magic\" }))"
    "  hl.dispatch(hl.dsp.workspace.toggle_special(\"magic\"))"
    "end"
  ];
  passthrough_lines =
    chord:
    optionals (chord != null) [
      "hl.define_submap(\"passthru\", \"reset\", function()"
      "  ${chord_line [ ] chord "hl.dsp.submap(\"reset\")"}"
      "end)"
    ];
  config_line =
    entry:
    let
      leaf = "${last entry.path} = ${entry.value}";
      nesting = name: inner: "${name} = { ${inner} }";
      nested = foldr nesting leaf (init entry.path);
    in
    "hl.config({ ${nested} })";
  config_entry = path: value: { inherit path value; };
  config_presence = entry: entry.value != null;
  option_value =
    conversion: value: if value == null then null else conversion value;
  integer_value = option_value toString;
  text_value = option_value lua_text;
  switch_value = option_value lua_text;
  inverse_value = option_value (value: lua_text (!value));
  arrangement_names = {
    master_arrangement = "master";
    dwindle_arrangement = "dwindle";
  };
  enumeration_value = names: option_value (value: names.${value});
  wake_value = events: event: if elem event events then lua_text true else null;
  swallowing_entries =
    class:
    optionals (class != null) [
      (config_entry [ "misc" "enable_swallow" ] (lua_text true))
      (config_entry [ "misc" "swallow_regex" ] (lua_text class))
    ];
  font_entries =
    font:
    optionals (font != null) [
      (config_entry [ "misc" "font_family" ] (lua_text font.family))
      (config_entry [ "group" "groupbar" "font_family" ] (lua_text font.family))
      (config_entry [ "group" "groupbar" "font_size" ] (toString font.size))
    ];
  class_expression = class: "^(${lib.escapeRegex class})$";
  terminal_absence = cymenixos.error.mismatch.type {
    path = [
      "adapters"
      "hyprland"
      "swallowing"
      "class"
    ];
    expectation =
      "a class of the swallowing, or a default terminal that names the class"
      + " of its window";
    finding = "nothing";
  };
  template = readFile ./foreign_code/hyprland.lua;
  placeholders = [
    "@graphical_session_program@"
    "@keyboard@"
    "@pointer_acceleration@"
    "@keyboard_repetition@"
    "@pointer_scrolling@"
    "@touchpad_scrolling@"
    "@configuration@"
    "@colors@"
    "@start_commands@"
    "@window_rules@"
    "@monitors@"
    "@chords@"
    "@key_bindings@"
  ];
  hypr_file = name: source: {
    path = ".config/hypr/${name}";
    inherit source;
  };
  increment_error = cymenixos.error.mismatch.type {
    path = [
      "window"
      "resizing"
      "increment"
    ];
    expectation = "an increment of the resizing, since a chord of the resizing is stated";
    finding = "nothing";
  };
in
adapter {
  port = desktop;
  name = "hyprland";
  kernel_interfaces = [ "linux" ];
  dependencies = {
    directories = type.option (
      type.adapter ports.flavors.applications.files.directories
    );
    realizations.desktop = type.realizations "desktop" channels.desktop;
  };
  realizations = [
    "applications"
    "home"
    "authorization"
  ];
  required_realizations = [ "authorization" ];
  settings = structure "hyprland" {
    package = field type.derivation { default = packages.hyprland; };
    monitors = field monitors { default = { }; };
    decoration = field decoration { default = { }; };
    branding = field branding { default = { }; };
    ecosystem = field ecosystem { default = { }; };
    workspaces = field workspaces { default = { }; };
    swallowing = option_field swallowing;
    lid = field lid { default = { }; };
    programs = list_field type.derivation;
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (settings) package;
      command = "${package}/bin/Hyprland";
      account_need = graphics_need entries.user;
      inherit (dependencies) lock directories;
      receptions = cymenixos.linux.offer_values dependencies.realizations.desktop;
      inherit (dependencies) authentication capture dictation;
      role_interfaces =
        optional (dictation != null) dictation
        ++ attrValues dependencies.mail.clients
        ++ attrValues capture.colors
        ++ attrValues capture.recording
        ++ attrValues capture.screenshots
        ++ attrValues dependencies.panels;
      role_bindings = role_interface: role_interface.key_bindings;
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
      font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      font = font_concern.value;
      keyboard_concern = cymenixos.concern {
        port = ports.flavors.input.keyboard;
        interface = dependencies.keyboard;
        exception = node.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      keyboard = keyboard_concern.value;
      pointer_concern = cymenixos.concern {
        port = ports.flavors.input.pointer;
        interface = dependencies.pointer;
        exception = node.input.pointer;
        path = [
          "input"
          "pointer"
        ];
      };
      pointer = pointer_concern.value;
      keyboard_presence = keyboard != null;
      terminal = default_interface dependencies.terminals;
      terminal_command = terminal.application.command or null;
      terminal_presence =
        stated_terminal: stated_terminal.command == terminal_command;
      terminal_offers = filter terminal_presence (
        field_values [ "terminals" ] receptions
      );
      terminal_class =
        if terminal_offers == [ ] then null else (head terminal_offers).window_class;
      inherit (settings) swallowing;
      swallowing_presence = swallowing != null;
      terminal_swallowing = swallowing_presence && swallowing.class == null;
      terminal_errors = optional (
        terminal_swallowing && terminal_class == null
      ) terminal_absence;
      swallowing_class =
        if !swallowing_presence then
          null
        else if swallowing.class != null then
          swallowing.class
        else if terminal_swallowing && terminal_class != null then
          class_expression terminal_class
        else
          null;
      angle_text = toString settings.decoration.border.gradient.angle;
      angled_colors = replaceStrings [ "@angle@" ] [ angle_text ] colors_template;
      colors = optionalString (theme != null) (
        cymenixos.appearance.palette_text theme.palette angled_colors
      );
      keyboard_layout = optionalString keyboard_presence (
        input_line "kb_layout" (lua_text keyboard.layout)
        + input_line "kb_options" (lua_text (concatStringsSep "," keyboard.options))
        + input_line "kb_variant" (lua_text (defaultTo "" keyboard.variant))
      );
      repetition = keyboard.repetition or null;
      keyboard_repetition = optionalString (repetition != null) (
        input_line "repeat_delay" (toString repetition.delay)
        + input_line "repeat_rate" (toString repetition.rate)
      );
      acceleration = pointer.acceleration or null;
      acceleration_profile = lua_text acceleration_profiles.${acceleration};
      pointer_acceleration = optionalString (acceleration != null) (
        input_line "accel_profile" acceleration_profile
      );
      scrolling = pointer.natural_scrolling or null;
      natural_scrolling = lua_text scrolling;
      scrolling_presence = scrolling != null;
      pointer_scrolling = optionalString scrolling_presence (
        input_line "natural_scroll" natural_scrolling
      );
      touchpad_scrolling = optionalString scrolling_presence (
        "  " + input_line "natural_scroll" natural_scrolling
      );
      inherit (settings.decoration) blur;
      inherit (node.display) wake_events;
      configuration_entries = [
        (config_entry [ "general" "layout" ] (
          text_value (enumeration_value arrangement_names node.layout.arrangement)
        ))
        (config_entry [ "general" "gaps_in" ] (integer_value node.layout.gaps.inner))
        (config_entry [ "general" "gaps_out" ] (integer_value node.layout.gaps.outer))
        (config_entry [ "general" "border_size" ] (
          integer_value node.decoration.border.size
        ))
        (config_entry [ "decoration" "rounding" ] (
          integer_value node.decoration.rounding
        ))
        (config_entry [ "input" "follow_mouse" ] (
          option_value (
            following: if following then "1" else "0"
          ) node.focus.pointer_following
        ))
        (config_entry [ "misc" "key_press_enables_dpms" ] (
          wake_value wake_events "key_press"
        ))
        (config_entry [ "misc" "mouse_move_enables_dpms" ] (
          wake_value wake_events "pointer_motion"
        ))
        (config_entry [ "decoration" "blur" "enabled" ] (switch_value blur.visibility))
        (config_entry [ "decoration" "blur" "passes" ] (integer_value blur.passes))
        (config_entry [ "decoration" "blur" "size" ] (integer_value blur.size))
        (config_entry [ "decoration" "blur" "noise" ] blur.noise)
        (config_entry [ "decoration" "blur" "contrast" ] blur.contrast)
        (config_entry [ "decoration" "blur" "brightness" ] blur.brightness)
        (config_entry [ "decoration" "blur" "vibrancy" ] blur.vibrancy.level)
        (config_entry [
          "decoration"
          "blur"
          "vibrancy_darkness"
        ] blur.vibrancy.darkness)
        (config_entry [ "decoration" "blur" "special" ] (
          switch_value blur.special_workspaces
        ))
        (config_entry [ "misc" "disable_hyprland_logo" ] (
          inverse_value settings.branding.logo
        ))
        (config_entry [ "misc" "disable_splash_rendering" ] (
          inverse_value settings.branding.splash
        ))
        (config_entry [ "ecosystem" "no_update_news" ] (
          inverse_value settings.ecosystem.news
        ))
        (config_entry [ "binds" "allow_workspace_cycles" ] (
          switch_value settings.workspaces.cycling
        ))
      ]
      ++ swallowing_entries swallowing_class
      ++ font_entries font;
      configuration_lines = concatStringsSep "\n" (
        map config_line (filter config_presence configuration_entries)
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
      wallpaper_presence = directories != null;
      wallpaper_directory = directories.paths.wallpapers;
      inherit (node.wallpapers) collection rotation;
      wallpaper_collection = if collection == null then "" else "${collection}";
      random_wallpaper = wallpaper_program wallpaper_directory wallpaper_collection;
      wallpaper_rotations = optional (rotation != null) (
        rotation_program random_wallpaper rotation
      );
      wallpaper_command =
        if rotation == null then "random-wallpaper" else "wallpaper";
      wallpaper_start_commands = optionals wallpaper_presence [
        "${awww}/bin/awww-daemon"
        wallpaper_command
      ];
      wallpaper_daemons = optional wallpaper_presence awww;
      wallpaper_programs = optionals wallpaper_presence (
        [ random_wallpaper ] ++ wallpaper_rotations
      );
      wallpaper_chord = if wallpaper_presence then chords.wallpaper else null;
      hyprctl = "${package}/bin/hyprctl";
      display_power =
        state: "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"${state}\" })'";
      display_off = display_power "off";
      lock_command = lock.command or display_off;
      inherit (settings.lid) restoration;
      restoration_properties =
        if restoration == null then
          [
            "mode = \"preferred\""
            "position = \"auto\""
          ]
        else
          [
            "mode = ${lua_text restoration.mode}"
            "position = ${lua_text restoration.position}"
            "scale = ${restoration.scale}"
          ];
      lid_program =
        monitor:
        let
          output = "output = \"${monitor}\"";
          inactive_monitor = concatStringsSep ", " [
            output
            "disabled = true"
          ];
          active_monitor = concatStringsSep ", " ([ output ] ++ restoration_properties);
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
      offered_start_commands = optional (authentication != null) authentication.agent;
      start_commands =
        wallpaper_start_commands
        ++ cursor_commands
        ++ offered_start_commands
        ++ node.start_commands;
      start_lines = concatStringsSep "\n" (map start_line start_commands);
      rule_lines = concatStringsSep "\n" (map rule_line node.window_rules);
      inherit (node) chords;
      inherit (node.window.resizing) increment;
      resizing_chords = attrValues chords.window.resizing;
      resizing_presence = any chord_presence resizing_chords;
      increment_errors = optional (
        resizing_presence && increment == null
      ) increment_error;
      resizing_entries = optionals (increment != null) (
        direction_entries chords.window.resizing (resizing_dispatcher increment)
      );
      reload_dispatcher = command_dispatcher "${hyprctl} reload";
      wallpaper_dispatcher = command_dispatcher "${random_wallpaper}/bin/random-wallpaper";
      key_entries = [
        (chord_entry chords.window.fullscreen "hl.dsp.window.fullscreen()")
        (chord_entry chords.window.closure "hl.dsp.window.close()")
        (chord_entry chords.session.reloading reload_dispatcher)
        (chord_entry chords.session.exit "hl.dsp.exit()")
        (chord_entry chords.window.floating "hl.dsp.window.float({ action = \"toggle\" })")
        (chord_entry wallpaper_chord wallpaper_dispatcher)
        (chord_entry chords.passthrough "hl.dsp.submap(\"passthru\")")
        (chord_entry chords.window.promotion "hl.dsp.layout(\"swapwithmaster\")")
      ]
      ++ workspace_entries chords.workspace.focus "hl.dsp.focus"
      ++ workspace_entries chords.workspace.movement "hl.dsp.window.move"
      ++ neighbour_entries chords.workspace.neighbours.movement "hl.dsp.window.move"
      ++ neighbour_entries chords.workspace.neighbours.focus "hl.dsp.focus"
      ++ neighbour_entries chords.workspace.neighbours.wheel "hl.dsp.focus"
      ++ direction_entries chords.focus (direction_dispatcher "hl.dsp.focus")
      ++ direction_entries chords.window.movement (
        direction_dispatcher "hl.dsp.window.move"
      )
      ++ resizing_entries
      ++ [ (chord_entry chords.scratchpad scratchpad_dispatcher) ];
      pointer_entries = [
        (chord_entry chords.pointer.dragging "hl.dsp.window.drag()")
        (chord_entry chords.pointer.resizing "hl.dsp.window.resize()")
      ];
      stated_key_entries = filter entry_presence key_entries;
      stated_pointer_entries = filter entry_presence pointer_entries;
      key_line = entry: chord_line [ ] entry.chord entry.dispatcher;
      pointer_line =
        entry: chord_line [ "mouse = true" ] entry.chord entry.dispatcher;
      chord_lines = concatStringsSep "\n" (
        passthrough_lines chords.passthrough
        ++ map key_line stated_key_entries
        ++ map pointer_line stated_pointer_entries
      );
      entry_chord = entry: entry.chord;
      binding_chord = binding: binding.chord;
      offered_bindings = concatMap role_bindings role_interfaces;
      control_protocol = "hyprland_socket";
      bindings = lid_bindings ++ offered_bindings ++ node.key_bindings;
      binding_lines = concatStringsSep "\n" (map binding_line bindings);
      stated_chords = concatLists [
        (map entry_chord stated_key_entries)
        (map entry_chord stated_pointer_entries)
        (map binding_chord bindings)
      ];
      replacements = [
        cymenixos.linux.paths.graphical_session_program
        keyboard_layout
        pointer_acceleration
        keyboard_repetition
        pointer_scrolling
        touchpad_scrolling
        configuration_lines
        colors
        start_lines
        rule_lines
        (monitor_text settings.monitors)
        chord_lines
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
      ]
      ++ wallpaper_daemons
      ++ [ at-spi2-core ]
      ++ wallpaper_programs
      ++ settings.programs
      ++ lid_programs;
      files = [
        (hypr_file "hyprland.lua" "${configuration}")
        (hypr_file ".luarc.json" "${language_server_configuration}")
      ];
    in
    {
      errors =
        cursor_concern.errors
        ++ theme_concern.errors
        ++ font_concern.errors
        ++ keyboard_concern.errors
        ++ pointer_concern.errors
        ++ terminal_errors
        ++ increment_errors
        ++ collision_errors stated_chords
        ++ cymenixos.linux.structures.desktop.control_protocol_errors {
          inherit control_protocol;
          requirements = field_values [ "control_protocols" ] receptions;
        };
      interface = {
        application = {
          inherit command;
          media_types = [ ];
        };
        display_protocol = "wayland";
        display.power = {
          deactivation = display_off;
          activation = display_power "on";
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "hyprland.desktop";
          };
          home = [
            {
              inherit programs files;
              probes = session_probes {
                account = entries.user;
                inherit terminal_command;
                wallpaper_presence = wallpaper_presence && collection != null;
              };
            }
          ];
          authorization = [ { needs = [ account_need ]; } ];
        };
      };
    };
}
