{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    mapAttrs
    removeAttrs
    ;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session) desktop;
  node = cymenixos.tree.nodes."flavors/session/desktop";
  marker_name = marker: marker.name;
  dependency_key = _: dependency: dependency.port.key;
  needs = removeAttrs desktop.dependencies [
    "lock"
    "cursor"
    "pointer"
    "theme"
    "fonts"
    "terminals"
    "dictation"
    "mail"
    "authentication"
    "capture"
    "panels"
  ];
  option_key = dependency: {
    inherit (dependency) variant;
    inherit (dependency.element.port) key;
  };
  fill =
    value:
    filling {
      type = desktop.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = desktop.settings;
        inherit value;
      }
    );
  binding = {
    chord.key = "F12";
    command = "true";
  };
  bindings = binding_fields: {
    key_bindings = [ (binding // binding_fields) ];
  };
  filled_binding = head (fill (bindings { })).key_bindings;
  no_directions = {
    left = null;
    right = null;
    up = null;
    down = null;
  };
  no_neighbours = {
    previous = null;
    next = null;
  };
in
[
  {
    name = "the desktop of a flavor is an option";
    outcome = desktop.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the adapter of the desktop needs an activation";
    outcome = desktop.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the desktop is a role of an account";
    outcome = map marker_name desktop.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the desktop of a flavor has no entries";
    outcome = desktop.entry;
    expectation = null;
  }
  {
    name = "the desktop needs a keyboard alone";
    outcome = mapAttrs dependency_key needs;
    expectation = {
      keyboard = "flavors.(flavor).input.keyboard";
    };
  }
  {
    name = "the desktop reads its lock screen where the flavor has one";
    outcome = option_key desktop.dependencies.lock;
    expectation = {
      variant = "option";
      key = "flavors.(flavor).session.desktop.lock.screen";
    };
  }
  {
    name = "the desktop reads the theme of the appearance where the flavor has one";
    outcome = option_key desktop.dependencies.theme;
    expectation = {
      variant = "option";
      key = "flavors.(flavor).appearance.theme";
    };
  }
  {
    name = "the desktop reads the pointer of the input where the flavor has one";
    outcome = option_key desktop.dependencies.pointer;
    expectation = {
      variant = "option";
      key = "flavors.(flavor).input.pointer";
    };
  }
  {
    name = "the desktop reads the cursor of the appearance where the flavor has one";
    outcome = option_key desktop.dependencies.cursor;
    expectation = {
      variant = "option";
      key = "flavors.(flavor).appearance.cursor";
    };
  }
  {
    name = "the desktop reads the font of text of the appearance where the flavor has one";
    outcome = option_key desktop.dependencies.fonts.text;
    expectation = {
      variant = "option";
      key = "flavors.(flavor).appearance.fonts.text";
    };
  }
  {
    name = "the desktop reads every terminal of the account by its name";
    outcome = option_key desktop.dependencies.terminals;
    expectation = {
      variant = "map";
      key = "flavors.(flavor).applications.terminal";
    };
  }
  {
    name = "the roles of the desktop live below it";
    outcome = node.children;
    expectation = [
      "authentication"
      "capture"
      "lock"
      "night_light"
      "notifications"
      "panel"
    ];
  }
  {
    name =
      "the desktop has no binding, no start command, no window rule, no lid"
      + " and no wallpapers by default";
    outcome = removeAttrs (fill { }) [
      "appearance"
      "chords"
      "layout"
      "decoration"
      "focus"
      "display"
      "window"
      "input"
    ];
    expectation = {
      key_bindings = [ ];
      start_commands = [ ];
      window_rules = [ ];
      lid.display = null;
      wallpapers = {
        collection = null;
        rotation = null;
      };
    };
  }
  {
    name = "the desktop binds no chord of the compositor by default";
    outcome = (fill { }).chords;
    expectation = {
      window = {
        fullscreen = null;
        closure = null;
        floating = null;
        promotion = null;
        movement = no_directions;
        resizing = no_directions;
      };
      focus = no_directions;
      workspace = {
        focus = [ ];
        movement = [ ];
        neighbours = {
          focus = no_neighbours;
          movement = no_neighbours;
          wheel = no_neighbours;
        };
      };
      pointer = {
        dragging = null;
        resizing = null;
      };
      session = {
        reloading = null;
        exit = null;
      };
      passthrough = null;
      scratchpad = null;
      wallpaper = null;
    };
  }
  {
    name =
      "the desktop leaves the layout, the decoration, the focus, the display and the"
      + " windows to the compositor by default";
    outcome = {
      inherit (fill { })
        layout
        decoration
        focus
        display
        window
        ;
    };
    expectation = {
      layout = {
        arrangement = null;
        gaps = {
          inner = null;
          outer = null;
        };
      };
      decoration = {
        border.size = null;
        rounding = null;
      };
      focus.pointer_following = null;
      display.wake_events = [ ];
      window.resizing.increment = null;
    };
  }
  {
    name = "a chord of the compositor fires once by default";
    outcome = (fill { chords.window.closure.key = "Q"; }).chords.window.closure;
    expectation = {
      modifiers = [ ];
      key = "Q";
      repetition = false;
    };
  }
  {
    name = "a chord of the compositor without its key misses a field";
    outcome = errors { chords.focus.left.modifiers = [ "SUPER" ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the chords of the workspaces are a list, one chord for each workspace";
    outcome = errors { chords.workspace.focus.key = "1"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the arrangement of the layout is a master or a dwindle arrangement";
    outcome = map errors [
      { layout.arrangement = "dwindle_arrangement"; }
      { layout.arrangement = "master"; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "the display wakes on a key press or a pointer motion alone";
    outcome = map errors [
      {
        display.wake_events = [
          "key_press"
          "pointer_motion"
        ];
      }
      { display.wake_events = [ "touch" ]; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "the interval of the rotation of the wallpapers is a duration";
    outcome = map errors [
      { wallpapers.rotation.interval.milliseconds = 3600000; }
      { wallpapers.rotation.interval = 3600; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "the desktop states an exception of the appearance";
    outcome = desktop.settings.fields.appearance.type;
    expectation = cymenixos.appearance.structures.exception;
  }
  {
    name = "a key binding fires once and rests while the screen is locked by default";
    outcome = {
      inherit (filled_binding) repetition lock_validity;
      inherit (filled_binding.chord) modifiers;
    };
    expectation = {
      repetition = false;
      lock_validity = false;
      modifiers = [ ];
    };
  }
  {
    name = "a key binding without its chord misses a field";
    outcome = errors {
      key_bindings = [ { command = "true"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a key binding without its command misses a field";
    outcome = errors {
      key_bindings = [ { chord.key = "F12"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a key binding repeats or fires once, never twice";
    outcome = errors (bindings {
      repetition = "twice";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a key binding takes a boolean as its validity while the screen is locked";
    outcome = errors (bindings {
      lock_validity = "always";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a key binding that stays active while the screen is locked conforms";
    outcome = errors (bindings {
      lock_validity = true;
    });
    expectation = [ ];
  }
  {
    name = "a collection of wallpapers that is a derivation conforms";
    outcome = errors {
      wallpapers.collection = {
        type = "derivation";
        outPath = "/walls";
      };
    };
    expectation = [ ];
  }
  {
    name = "a collection of wallpapers that is a path of text is a mismatch";
    outcome = errors { wallpapers.collection = "/walls"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the display of the lid is the name of its connector";
    outcome = errors { lid.display = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "the desktop receives through its channel only the control protocols and the terminals"
      + " of its roles, which are artifacts of Linux";
    outcome = attrNames cymenixos.linux.structures.channels.desktop.fields;
    expectation = [
      "control_protocols"
      "terminals"
    ];
  }
  {
    name =
      "the desktop reads the key bindings of the dictation, the clients of the mail, the"
      + " captures and the panels, and the agent of the authentication, through their ports";
    outcome = map (location: location.name) (
      cymenixos.dependency.locations {
        inherit (desktop.dependencies)
          dictation
          mail
          authentication
          capture
          panels
          ;
      }
    );
    expectation = [
      "authentication"
      "dictation"
      "panels"
      "capture.colors"
      "capture.recording"
      "capture.screenshots"
      "mail.clients"
    ];
  }
  {
    name = "the interface of the desktop is an application and the protocol of its display";
    outcome = {
      application =
        desktop.interface.fields.application.type
        == cymenixos.applications.structures.application;
      protocols = desktop.interface.fields.display_protocol.type.names;
    };
    expectation = {
      application = true;
      protocols = [
        "wayland"
        "x11"
      ];
    };
  }
  {
    name = "a desktop offers no commands that switch the display off and on until it states them";
    outcome = filling {
      type = desktop.interface.fields.display.type;
      value = { };
    };
    expectation.power = null;
  }
  {
    name = "a desktop that states the power of its displays names a command for each switch";
    outcome = map (power_error: power_error.variant) (
      type.errors {
        type = desktop.interface.fields.display.type;
        value.power.deactivation = "/bin/displays-off";
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a window rule tiles its window without centering it and retains its opacity by default";
    outcome = head (fill { window_rules = [ { class = "kitty"; } ]; }).window_rules;
    expectation = {
      class = "kitty";
      arrangement = "tiled_window";
      centering = false;
      opacity = null;
    };
  }
  {
    name = "a window rule tiles or floats its window, never anything else";
    outcome = errors {
      window_rules = [
        {
          class = "kitty";
          arrangement = "floating";
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a window rule without its class misses a field";
    outcome = errors { window_rules = [ { centering = true; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface of a desktop names no control protocol, which only a system knows";
    outcome = desktop.interface.fields ? control_protocol;
    expectation = false;
  }
  {
    name = "a control protocol of the desktop is a known protocol, never any text";
    outcome = map (protocol_error: protocol_error.variant) (
      type.errors {
        type = cymenixos.linux.structures.channels.desktop;
        value.control_protocols = [ "sway_socket" ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
]
