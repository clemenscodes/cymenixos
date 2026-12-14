{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    type
    ;
  inherit (cymenixos.process) invocation;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications.text) editors;
  inherit (cymenixos.tree.nodes."flavors/applications/text/editors".adapters)
    vscode
    zed
    ;
  zed_settings = filling {
    type = zed.settings;
    value = { };
  };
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
    outcome = editors.adapters.name;
    expectation = "list";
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
    expectation = cymenixos.applications.structures.application;
  }
  {
    name = "an editor compares no files by default";
    outcome = {
      inherit (filled_interface) comparison;
      inherit (filled_interface.application) media_types;
    };
    expectation = {
      comparison = {
        difference = null;
        merge = null;
      };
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
    name = "the port of the editors reads the theme alone";
    outcome = attrNames editors.dependencies;
    expectation = [ "theme" ];
  }
  {
    name = "zed reads the fonts, the region, the keyboard and the selection of the flavor";
    outcome = {
      region =
        zed.dependencies.region
        == type.option (type.adapter cymenixos.tree.ports.flavors.region);
      keyboard =
        zed.dependencies.keyboard
        == type.option (type.adapter cymenixos.tree.ports.flavors.input.keyboard);
      selection =
        zed.dependencies.selection
        == type.map (type.adapter cymenixos.tree.ports.flavors.session.shell.selection);
      fonts = attrNames zed.dependencies.fonts;
      vscode_fonts = attrNames vscode.dependencies.fonts;
    };
    expectation = {
      region = true;
      keyboard = true;
      selection = true;
      fonts = [
        "monospace"
        "text"
      ];
      vscode_fonts = [ "monospace" ];
    };
  }
  {
    name = "zed leaves its keys to the keyboard by default";
    outcome = zed_settings.input.keyboard.bindings.style;
    expectation = null;
  }
  {
    name = "the exception of the region of zed states no clock by default";
    outcome = zed_settings.region.clock.hour_cycle;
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
