{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  inherit (cymenixos.process) invocation;
  inherit (cymenixos.tree.ports.flavors.applications.text) editors;
  filled_settings = filling {
    type = editors.settings;
    value = { };
  };
  application.command = "editor";
  filled_interface = filling {
    type = editors.interface;
    value = {
      inherit application;
      surface = "terminal";
    };
  };
  variant = stated_error: stated_error.variant;
  interface_errors =
    value:
    let
      stated_errors = type.errors {
        type = editors.interface;
        inherit value;
      };
    in
    map variant stated_errors;
  comparison_invocation = invocation "/bin/editor" [ "-d" ];
  marker_name = marker: marker.name;
in
[
  {
    name = "the editors of text are a role of an account";
    outcome = map marker_name editors.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of an editor of text costs an activation";
    outcome = editors.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the editors of text";
    outcome = editors.presence;
    expectation = presence.option;
  }
  {
    name = "every editor of text is one of a list of adapters";
    outcome = editors.adapters.name;
    expectation = "list";
  }
  {
    name = "the editors name no default editor by default";
    outcome = filled_settings.default_editor;
    expectation = null;
  }
  {
    name = "the default editor is the name of a selected adapter or none";
    outcome = editors.settings.fields.default_editor.type;
    expectation = type.option type.selection;
  }
  {
    name = "an editor states an exception of the appearance at its node";
    outcome = editors.settings.fields.appearance.type;
    expectation = cymenixos.appearance.structures.exception;
  }
  {
    name = "the application of an editor is the application of every role";
    outcome = editors.interface.fields.application.type;
    expectation = cymenixos.linux.structures.applications.application;
  }
  {
    name = "an editor compares no files by default";
    outcome = {
      inherit (filled_interface) comparison;
      inherit (filled_interface.application) desktop_entry media_types;
    };
    expectation = {
      comparison = {
        difference = null;
        merge = null;
      };
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "an editor that compares files states a difference and a merge";
    outcome = interface_errors {
      inherit application;
      surface = "window";
      comparison = {
        difference = {
          invocation = comparison_invocation;
          files = [
            "original"
            "revision"
          ];
        };
        merge = {
          invocation = comparison_invocation;
          files = [
            "current_version"
            "incoming_version"
            "base"
            "result"
          ];
        };
      };
    };
    expectation = [ ];
  }
  {
    name = "a file of a merge is a version, the base or the result, never a pronoun";
    outcome = interface_errors {
      inherit application;
      surface = "window";
      comparison.merge = {
        invocation = comparison_invocation;
        files = [ "ours" ];
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an editor shows a text in a terminal or a window, never a boolean";
    outcome = interface_errors {
      inherit application;
      surface = true;
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an editor without its surface misses a field";
    outcome = interface_errors { inherit application; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an editor without the command of its application misses a field";
    outcome = interface_errors {
      application = { };
      surface = "terminal";
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "every editor reads the region where the flavor has one";
    outcome =
      editors.dependencies.region
      == type.option (type.adapter cymenixos.tree.ports.flavors.region);
    expectation = true;
  }
  {
    name = "every editor reads the keyboard and the selection where the flavor has them";
    outcome = {
      keyboard =
        editors.dependencies.keyboard
        == type.option (type.adapter cymenixos.tree.ports.flavors.input.keyboard);
      selection =
        editors.dependencies.selection
        == type.map (type.adapter cymenixos.tree.ports.flavors.session.shell.selection);
    };
    expectation = {
      keyboard = true;
      selection = true;
    };
  }
  {
    name = "the editors leave their keys to the keyboard by default";
    outcome = filled_settings.input.keyboard.bindings.style;
    expectation = null;
  }
  {
    name = "the exception of the region states no clock by default";
    outcome = filled_settings.region.clock.hour_cycle;
    expectation = null;
  }
  {
    name = "an editor states no position by default";
    outcome = filled_interface.position;
    expectation = null;
  }
  {
    name = "an editor states the invocation that opens a file at a line";
    outcome = interface_errors {
      application.command = "editor";
      surface = "terminal";
      position.invocation = {
        program = "editor";
        arguments = [
          {
            variant = "text";
            text = "+@line@";
          }
          {
            variant = "text";
            text = "@file@";
          }
        ];
      };
    };
    expectation = [ ];
  }
]
