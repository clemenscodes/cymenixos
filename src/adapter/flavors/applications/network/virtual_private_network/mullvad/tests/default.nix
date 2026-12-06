{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  inherit (builtins) head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  machine_network = {
    adapter = "mullvad";
    account_file = "/run/secrets/mullvad";
  };
  application_instance =
    network:
    fixture.instance {
      applications.network.virtual_private_network.adapter = "mullvad";
      key = "network.virtual_private_network";
      flavor = { inherit network; };
    };
  application = application_instance {
    virtual_private_network = machine_network;
  };
  values = path: contribution.values path application.contributions;
  services = values [
    "session"
    "services"
    "graphical_session"
  ];
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    arguments = map argument_text service.invocation.arguments;
  };
  application_program = (head services).invocation.program;
  error_variant = stated_error: stated_error.variant;
  networkless_errors = map error_variant (application_instance { }).errors;
in
[
  {
    name = "the program of Mullvad installs itself for its user";
    outcome = map fixture.program_name (values [ "programs" ]);
    expectation = [ "mullvad-vpn" ];
  }
  {
    name = "the program of Mullvad runs as a service of the graphical session of alice";
    outcome = map service_summary services;
    expectation = [
      {
        name = "mullvad_gui";
        arguments = [ ];
      }
    ];
  }
  {
    name = "the service of Mullvad starts its program through the setup of its settings";
    outcome = match ".*/bin/mullvad-gui" application_program != null;
    expectation = true;
  }
  {
    name = "the program of Mullvad keeps its settings across starts";
    outcome = values [
      "persistence"
      "directories"
    ];
    expectation = [ ".config/Mullvad VPN" ];
  }
  {
    name = "an instance of the program of Mullvad has no errors";
    outcome = application.errors;
    expectation = [ ];
  }
  {
    name = "the program of Mullvad needs the network of the machine";
    outcome = networkless_errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
]
