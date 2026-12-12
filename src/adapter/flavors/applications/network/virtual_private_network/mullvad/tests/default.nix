{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins) head match;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  machine_network = {
    adapter = "mullvad";
    account_file = "/run/secrets/mullvad";
  };
  application_instance = declared_instance { };
  declared_instance =
    declaration: network:
    fixture.instance {
      applications.network.virtual_private_network = {
        adapter = "mullvad";
      }
      // declaration;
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
  declared_application =
    declared_instance
      {
        startup.minimization = "presence";
        notifications = "absence";
        adapters.mullvad.icon.palette = "single_color";
      }
      {
        virtual_private_network = machine_network;
      };
  declared_services = contribution.values [
    "session"
    "services"
    "graphical_session"
  ] declared_application.contributions;
  error_variant = stated_error: stated_error.variant;
  mullvad =
    cymenixos.tree.nodes."flavors/applications/network/virtual_private_network".adapters.mullvad;
  notification_service.sender = "notify-send";
  german_region.language = {
    tag = "de-DE";
    code = "de";
    locale = "de_DE.UTF-8";
  };
  filter_arguments =
    {
      node_value ? { },
      notifications ? notification_service,
      panels ? { },
      region ? null,
    }:
    let
      outcome = mullvad.implementation {
        node = filling {
          type = mullvad.port.settings;
          value = node_value;
        };
        settings = filling {
          type = mullvad.settings;
          value = { };
        };
        dependencies = {
          virtual_private_network = { };
          inherit notifications panels region;
        };
      };
      service_values = contribution.values [
        "session"
        "services"
        "graphical_session"
      ] (fixture.implementation_values outcome);
    in
    map argument_text (head service_values).invocation.arguments;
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
        arguments = [ ".enableSystemNotifications = false" ];
      }
    ];
  }
  {
    name = "the service of Mullvad sets every declared key of its settings";
    outcome = map service_summary declared_services;
    expectation = [
      {
        name = "mullvad_gui";
        arguments = [
          ".startMinimized = true | .monochromaticIcon = true | .enableSystemNotifications = false"
        ];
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
  {
    name = "the program of Mullvad keeps its notifications where a service shows them";
    outcome = filter_arguments { };
    expectation = [ ];
  }
  {
    name = "the program of Mullvad keeps its notifications where a panel serves them";
    outcome = filter_arguments {
      notifications = null;
      panels.quickshell.notifications = notification_service;
    };
    expectation = [ ];
  }
  {
    name = "the program of Mullvad turns its notifications off without a service";
    outcome = filter_arguments {
      notifications = null;
      panels.quickshell.notifications = null;
    };
    expectation = [ ".enableSystemNotifications = false" ];
  }
  {
    name = "stated notifications of Mullvad win over the absence of a service";
    outcome = filter_arguments {
      notifications = null;
      node_value.notifications = "presence";
    };
    expectation = [ ".enableSystemNotifications = true" ];
  }
  {
    name = "the program of Mullvad shows its window in the language of the region of the flavor";
    outcome = filter_arguments { region = german_region; };
    expectation = [ ".preferredLocale = \"de\"" ];
  }
  {
    name = "the program of Mullvad keeps its language where the node declines the region";
    outcome = filter_arguments {
      region = german_region;
      node_value.region.presence = "absence";
    };
    expectation = [ ];
  }
]
