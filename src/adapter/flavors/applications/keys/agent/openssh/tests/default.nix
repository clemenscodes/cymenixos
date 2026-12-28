{
  cymenixos,
  fixture,
}:
let
  inherit (fixture) program_names session_variables;
  agent_instance =
    agent:
    fixture.instance {
      applications.keys.agent = {
        adapter = [ "openssh" ];
      }
      // agent;
      key = "keys.agent.adapters.openssh";
    };
  default_instance = agent_instance { };
  homes = default_instance.realization.home;
  service_values =
    agent_homes:
    cymenixos.linux.field_values [ "session" "services" "login" ] agent_homes;
  service_name = service: service.name;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
  lifetime_instance = agent_instance {
    adapters.openssh.key_lifetime.milliseconds = 3600000;
  };
in
[
  {
    name = "a machine whose agent of the keys is openssh assembles";
    outcome = map cymenixos.error.description default_instance.errors;
    expectation = [ ];
  }
  {
    name = "openssh installs the programs of its agent";
    outcome = program_names homes;
    expectation = [ "openssh" ];
  }
  {
    name = "openssh starts its agent with the first login of its user";
    outcome = map service_name (service_values homes);
    expectation = [ "ssh_agent" ];
  }
  {
    name = "an agent without a key lifetime retains its keys";
    outcome = map service_arguments (service_values homes);
    expectation = [ [ ] ];
  }
  {
    name = "the key lifetime of the agent reaches ssh-agent in seconds";
    outcome = map service_arguments (
      service_values lifetime_instance.realization.home
    );
    expectation = [
      [
        "-t"
        "3600"
      ]
    ];
  }
  {
    name = "every session of the user finds the socket of the agent through pam_env";
    outcome = session_variables homes;
    expectation = [
      {
        name = "SSH_AUTH_SOCK";
        value = "\${XDG_RUNTIME_DIR}/ssh-agent";
        separator = null;
      }
    ];
  }
  {
    name = "the agent of openssh offers no program and no socket of its own to other roles";
    outcome = {
      inherit (default_instance.interface) programs sockets;
    };
    expectation = {
      programs = null;
      sockets = null;
    };
  }
  {
    name = "openssh is the default agent where the node names it";
    outcome = {
      unnamed_default = default_instance.interface.default_selection;
      named_default =
        (agent_instance { default_agent = "openssh"; }).interface.default_selection;
    };
    expectation = {
      unnamed_default = false;
      named_default = true;
    };
  }
]
