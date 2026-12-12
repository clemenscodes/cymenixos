{ cymenixos, platform, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  desktop = {
    adapter = "hyprland";
    authentication.adapter = "polkit_kde_agent";
  };
  agent = fixture.instance {
    scope = "session";
    key = "desktop.authentication";
    flavor = fixture.desktop_flavor desktop;
  };
  values = path: contribution.values path agent.contributions;
  prompt_name = agent.interface.passphrase_prompt.pname;
  program_pattern = ".*-polkit-kde-agent-1-.*/libexec/polkit-kde-authentication-agent-1";
  program_presence = command: match program_pattern command != null;
in
[
  {
    name = "the agent of KDE starts with the desktop of alice";
    outcome = map program_presence (values [ "start_commands" ]);
    expectation = [ true ];
  }
  {
    name = "the agent of KDE is no service of the account services";
    outcome = values [
      "session"
      "services"
      "graphical_session"
    ];
    expectation = [ ];
  }
  {
    name = "an instance of the agent of KDE has no errors";
    outcome = agent.errors;
    expectation = [ ];
  }
  {
    name = "the agent of KDE offers the pinentry of Qt as the prompt of a passphrase";
    outcome = prompt_name;
    expectation = "pinentry-qt";
  }
]
