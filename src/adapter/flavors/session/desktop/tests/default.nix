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
in
[
  {
    name = "the desktop of a flavor is an option";
    outcome = desktop.presence.name;
    expectation = "option";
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
    name = "the desktop needs a keyboard and the directories of the person alone";
    outcome = mapAttrs dependency_key needs;
    expectation = {
      directories = "flavors.(flavor).applications.files.directories";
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
    name = "the roles of the desktop live below it";
    outcome = node.children;
    expectation = [
      "authentication"
      "capture"
      "lock"
      "notifications"
      "panel"
    ];
  }
  {
    name = "the desktop has no binding, no start command, no lid and no wallpapers by default";
    outcome = removeAttrs (fill { }) [ "appearance" ];
    expectation = {
      key_bindings = [ ];
      start_commands = [ ];
      lid.display = null;
      wallpapers = null;
    };
  }
  {
    name = "the desktop states an exception of the appearance";
    outcome = desktop.settings.fields.appearance.type;
    expectation = cymenixos.appearance.structures.exception;
  }
  {
    name = "a key binding fires once and rests while the screen is locked by default";
    outcome = {
      inherit (filled_binding) repetition validity;
      inherit (filled_binding.chord) modifiers;
    };
    expectation = {
      repetition = "single_activation";
      validity = "lock_exclusion";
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
    name = "a key binding is active while the screen is locked or rests, never always";
    outcome = errors (bindings {
      validity = "always";
    });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a key binding that stays active while the screen is locked conforms";
    outcome = errors (bindings {
      validity = "lock_inclusion";
    });
    expectation = [ ];
  }
  {
    name = "a collection of wallpapers that is a derivation conforms";
    outcome = errors {
      wallpapers = {
        type = "derivation";
        outPath = "/walls";
      };
    };
    expectation = [ ];
  }
  {
    name = "a collection of wallpapers that is a path of text is a mismatch";
    outcome = errors { wallpapers = "/walls"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the display of the lid is the name of its connector";
    outcome = errors { lid.display = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the desktop receives the key bindings and the start commands of its roles";
    outcome = attrNames desktop.reception.structure.fields;
    expectation = [
      "key_bindings"
      "start_commands"
    ];
  }
  {
    name = "the interface of the desktop is an application and the protocol of its display";
    outcome = {
      application =
        desktop.interface.fields.application.type
        == cymenixos.linux.structures.applications.application;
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
]
