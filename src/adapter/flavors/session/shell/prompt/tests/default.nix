{ core, platform }:
let
  inherit (core.module_system)
    cost
    presence
    type
    ;
  port = platform.tree.ports.flavors.session.shell.prompt;
  type_errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  setting_errors = type_errors port.settings;
  interface_errors = type_errors port.interface;
in
[
  {
    name = "the prompt of the shell belongs to a user";
    outcome = port.markers;
    expectation = [ core.authority.account_marker ];
  }
  {
    name = "replacing the prompt of the shell costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the prompt of the shell out";
    outcome = port.presence;
    expectation = presence.option;
  }
  {
    name = "the prompt of the shell has no entries";
    outcome = port.entry;
    expectation = null;
  }
  {
    name = "the prompt of the shell has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the prompt of the shell receives nothing";
    outcome = port.reception;
    expectation = null;
  }
  {
    name = "the interface of the prompt states its rendering";
    outcome = interface_errors {
      rendering = {
        program = "/bin/starship";
        arguments = [
          {
            variant = "text";
            text = "prompt";
          }
        ];
      };
    };
    expectation = [ ];
  }
  {
    name = "the interface of the prompt without its rendering misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the prompt offers no command of an application";
    outcome = interface_errors {
      rendering.program = "/bin/starship";
      command = "starship";
    };
    expectation = [ "field_excess" ];
  }
]
