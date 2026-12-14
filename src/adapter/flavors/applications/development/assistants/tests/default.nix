{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.development) assistants;
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.session.desktop) notifications;
  inherit (cymenixos.tree.nodes."flavors/applications/development/assistants")
    adapters
    ;
  adapter_errors = name: structure_errors adapters.${name}.settings;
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
    outcome = assistants.adapters.name;
    expectation = "list";
  }
  {
    name = "a change of an assistant needs an activation";
    outcome = assistants.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the assistants belong to an account";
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
        type = adapters.claude_code.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a color of the exception of the appearance is a text, never a number";
    outcome = adapter_errors "opencode" { appearance.theme.palette.accent = 1; };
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
    name = "the port of the assistants reads no theme and no notifications";
    outcome = attrNames assistants.dependencies;
    expectation = [ ];
  }
  {
    name = "claude_code and opencode read the theme, which codex leaves out";
    outcome = {
      claude_code = adapters.claude_code.dependencies ? theme;
      codex = adapters.codex.dependencies ? theme;
      opencode = adapters.opencode.dependencies ? theme;
    };
    expectation = {
      claude_code = true;
      codex = false;
      opencode = true;
    };
  }
  {
    name = "claude_code and codex read the notifications where the flavor serves them";
    outcome = {
      claude_code =
        adapters.claude_code.dependencies.notifications
        == type.option (type.adapter notifications);
      codex =
        adapters.codex.dependencies.notifications
        == type.option (type.adapter notifications);
      opencode = adapters.opencode.dependencies ? notifications;
    };
    expectation = {
      claude_code = true;
      codex = true;
      opencode = false;
    };
  }
  {
    name = "claude_code follows the notifications of the flavor by default";
    outcome =
      (filling {
        type = adapters.claude_code.settings;
        value = { };
      }).notifications;
    expectation = null;
  }
  {
    name = "codex declines notifications only by a boolean";
    outcome = map (adapter_errors "codex") [
      { notifications = false; }
      { notifications = "silence"; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
]
