{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  connections = fixture.instance {
    applications.network.connections.adapter = "network_manager_applet";
    key = "network.connections";
  };
  values = path: contribution.values path connections.contributions;
  service_summary = service: {
    inherit (service) name;
    arguments = map (argument: argument.text) service.invocation.arguments;
  };
in
[
  {
    name = "the applet of NetworkManager installs itself for its user";
    outcome = map fixture.program_name (values [ "programs" ]);
    expectation = [ "network-manager-applet" ];
  }
  {
    name = "the applet runs as an indicator in the graphical session";
    outcome = map service_summary (values [
      "session"
      "services"
      "graphical_session"
    ]);
    expectation = [
      {
        name = "network_manager_applet";
        arguments = [ "--indicator" ];
      }
    ];
  }
  {
    name = "an instance of the applet has no errors";
    outcome = connections.errors;
    expectation = [ ];
  }
]
