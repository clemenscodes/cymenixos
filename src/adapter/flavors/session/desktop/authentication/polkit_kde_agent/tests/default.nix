{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins) match;
  desktop = {
    adapter = "hyprland";
    authentication.adapter = "polkit_kde_agent";
  };
  agent = fixture.instance {
    scope = "session";
    key = "desktop.authentication";
    flavor = fixture.desktop_flavor desktop;
  };
  agent_adapter =
    cymenixos.tree.nodes."flavors/session/desktop/authentication".adapters.polkit_kde_agent;
  program_pattern = ".*-polkit-kde-agent-1-.*/libexec/polkit-kde-authentication-agent-1";
  program_presence = command: match program_pattern command != null;
in
[
  {
    name = "the agent of KDE is the agent its interface offers the desktop of alice";
    outcome = program_presence agent.interface.agent;
    expectation = true;
  }
  {
    name = "the agent of KDE offers Linux nothing, so it is no service of the account services";
    outcome = agent.realization;
    expectation = null;
  }
  {
    name = "an instance of the agent of KDE has no errors";
    outcome = agent.errors;
    expectation = [ ];
  }
  {
    name = "the agent of KDE declares no settings of its own";
    outcome = agent_adapter.settings.fields;
    expectation = { };
  }
]
