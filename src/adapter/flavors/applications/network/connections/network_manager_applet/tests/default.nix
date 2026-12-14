{
  cymenixos,
  fixture,
}:
let
  connections_instance =
    connections:
    fixture.instance {
      applications.network.connections = {
        adapter = "network_manager_applet";
      }
      // connections;
      key = "network.connections";
    };
  connections = connections_instance { };
  declared_connections = connections_instance {
    adapters.network_manager_applet.package = cymenixos.packages.hello;
  };
  values = path: cymenixos.linux.field_values path connections.realization.home;
  applet =
    cymenixos.tree.nodes."flavors/applications/network/connections".adapters.network_manager_applet;
  panel_arguments =
    panels:
    let
      outcome = applet.implementation {
        settings = cymenixos.filling {
          type = applet.settings;
          value = { };
        };
        dependencies = { inherit panels; };
      };
      services = cymenixos.linux.field_values [
        "session"
        "services"
        "graphical_session"
      ] outcome.interface.realization.home;
    in
    map service_arguments services;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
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
    name = "the declared package of the applet reaches the programs of its user";
    outcome = fixture.program_names declared_connections.realization.home;
    expectation = [ "hello" ];
  }
  {
    name = "the applet runs in the graphical session, in the tray of no panel by default";
    outcome = map service_summary (values [
      "session"
      "services"
      "graphical_session"
    ]);
    expectation = [
      {
        name = "network_manager_applet";
        arguments = [ ];
      }
    ];
  }
  {
    name = "an instance of the applet has no errors";
    outcome = connections.errors;
    expectation = [ ];
  }
  {
    name = "the applet runs as an indicator where a panel hosts the tray";
    outcome = panel_arguments {
      quickshell.tray = true;
    };
    expectation = [ [ "--indicator" ] ];
  }
  {
    name = "the applet runs without an indicator where no panel hosts the tray";
    outcome = panel_arguments {
      quickshell.tray = false;
    };
    expectation = [ [ ] ];
  }
]
