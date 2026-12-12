{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.development) assistants;
  inherit (cymenixos.tree.ports.flavors.session.desktop) notifications;
  error_variant = stated_error: stated_error.variant;
  structure_errors =
    stated_type: value:
    map error_variant (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
  errors = structure_errors assistants.settings;
  interface_errors = structure_errors assistants.interface;
  marker_name = marker: marker.name;
  agent_server = {
    program = "/bin/agent";
    arguments = [ ];
  };
in
[
  {
    name = "the assistants of development are an option";
    outcome = assistants.presence.name;
    expectation = "option";
  }
  {
    name = "a change of an assistant needs an activation";
    outcome = assistants.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the assistants belong to a person";
    outcome = map marker_name assistants.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an entry of the assistants is an assistant";
    outcome = assistants.adapters.name;
    expectation = "list";
  }
  {
    name = "an assistant has no setting of its port";
    outcome = errors { model = "large"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the exception of the appearance states no color by default";
    outcome =
      (filling {
        type = assistants.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a color of the exception of the appearance is a text, never a number";
    outcome = errors { appearance.theme.palette.accent = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an assistant states no agent server by default";
    outcome =
      (filling {
        type = assistants.interface;
        value = { };
      }).agent_server;
    expectation = null;
  }
  {
    name = "the agent server of an assistant is an invocation";
    outcome = interface_errors { inherit agent_server; };
    expectation = [ ];
  }
  {
    name = "the agent server of an assistant is an invocation, never a text";
    outcome = interface_errors { agent_server = "/bin/agent"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "every assistant reads the notifications where the flavor serves them";
    outcome =
      assistants.dependencies.notifications
      == type.option (type.adapter notifications);
    expectation = true;
  }
  {
    name = "the assistants follow the notifications of the flavor by default";
    outcome =
      (filling {
        type = assistants.settings;
        value = { };
      }).notifications;
    expectation = null;
  }
  {
    name = "the assistants decline notifications only by presence or absence";
    outcome = map errors [
      { notifications = "absence"; }
      { notifications = "silence"; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
]
