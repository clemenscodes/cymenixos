{ cymenixos, ... }:
let
  inherit (builtins)
    derivation
    elemAt
    filter
    fromJSON
    head
    isString
    match
    readFile
    split
    toJSON
    unsafeDiscardStringContext
    ;
  inherit (cymenixos) filling type;
  cups_files_lines = split "\n" (readFile ../foreign_code/cups-files.conf);
  cups_files_line =
    line:
    isString line
    && match "(SystemGroup|AccessLog|ErrorLog|PageLog) .*" line != null;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/printing";
  inherit (node.adapters) cups;
  driver = derivation {
    name = "driver-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  printing_node =
    value:
    filling {
      type = node.port.settings;
      inherit value;
    };
  discovery = { };
  outcome =
    {
      printing ? { },
      settings ? { },
      service_discovery ? null,
      locale ? null,
    }:
    cups.implementation {
      node = printing_node printing;
      settings = filling {
        type = cups.settings;
        value = settings;
      };
      dependencies = { inherit service_discovery locale; };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  plan_document = name: plan: {
    outPath = toJSON ({ inherit name; } // plan);
  };
  plan_cymenixos = cymenixos // {
    plan_file.executable = plan_document;
  };
  plan_cups = import ../. { cymenixos = plan_cymenixos; };
  plan_services =
    (plan_cups.implementation {
      node = printing_node { };
      settings = filling {
        type = cups.settings;
        value = { };
      };
      dependencies = {
        service_discovery = null;
        locale = null;
      };
    }).contributions;
  init_services =
    (head (filter (receiver_match (port_key "startup.init")) plan_services))
    .value.services;
  service_plan =
    index:
    fromJSON (
      unsafeDiscardStringContext (elemAt init_services index).invocation.program
    );
  program_name = invocation: baseNameOf invocation.program;
  step_summary = step: {
    inherit (step) name;
    inherit (step.retry) time_bound;
  };
  plan_summary = plan: {
    inherit (plan) name;
    steps = map step_summary plan.steps;
    handoff = program_name plan.handoff;
    rescue = if plan ? rescue then program_name plan.rescue else null;
  };
  receiver_match = key: contribution: contribution.receiver.key == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    arguments: key:
    let
      inherit (outcome arguments) contributions;
      received = filter (receiver_match (port_key key)) contributions;
    in
    (head received).value;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  argument_text = argument: argument.text;
  service_names =
    arguments:
    let
      init = received_value arguments "startup.init";
    in
    map (service: service.name) init.services;
  server = head (received_value { } "startup.init").services;
  discovering_services =
    (received_value { service_discovery = discovery; } "startup.init").services;
  discovery_service = elemAt discovering_services 3;
  firewall = arguments: received_value arguments "network.protection.firewall";
  openings = arguments: (firewall arguments).openings;
  hierarchy = arguments: received_value arguments "base.hierarchy";
  transition_step = head (hierarchy { }).steps.transition;
  configuration_source =
    arguments: (head (hierarchy arguments).configuration_files).source;
  configuration_change =
    arguments: configuration_source { } != configuration_source arguments;
  machine_locale = language_tag: paper: {
    inherit language_tag paper;
    archive = "/usr/lib/locale/locale-archive";
  };
  german_locale = machine_locale "de_DE.UTF-8" "a4";
  locale_source =
    locale: printing:
    configuration_source {
      inherit locale printing;
    };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = cups.settings;
        inherit value;
      }
    );
  default_settings = filling {
    type = cups.settings;
    value = { };
  };
in
[
  {
    name = "cups contributes to eight ports of the flavor";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { }).contributions;
    expectation = [
      "flavors.(flavor).network.protection.firewall"
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "cups keeps the firewall closed and the drivers of HP by default";
    outcome = {
      inherit (default_settings) firewall;
      drivers = map package_name default_settings.drivers;
    };
    expectation = {
      firewall = "closure";
      drivers = [ "hplip" ];
    };
  }
  {
    name = "the print server, the color manager and the helper for the policies are three services";
    outcome = service_names { };
    expectation = [
      "cups"
      "colord"
      "cups-pk-helper"
    ];
  }
  {
    name = "the print server waits for the bus and for the color manager on it";
    outcome = {
      program = package_name server.invocation.program;
      dependencies = map (port: port.key) server.dependencies;
    };
    expectation = {
      program = "cups-start";
      dependencies = [ "flavors.(flavor).services.message_bus" ];
    };
  }
  {
    name = "the color manager runs as its own account with its state";
    outcome =
      let
        color = elemAt (received_value { } "startup.init").services 1;
      in
      {
        arguments = map argument_text color.invocation.arguments;
        state = map (step: step.name) (hierarchy { }).steps.transition;
      };
    expectation = {
      arguments = [
        "--reuid=colord"
        "--regid=colord"
        "--init-groups"
        "--"
        "${cymenixos.packages.colord}/libexec/colord"
      ];
      state = [
        "cups_server_root"
        "color_state"
      ];
    };
  }
  {
    name = "a service for discovery adds the browser of CUPS to the services";
    outcome = service_names { service_discovery = discovery; };
    expectation = [
      "cups"
      "colord"
      "cups-pk-helper"
      "cups-browsed"
    ];
  }
  {
    name = "the browser of CUPS finds the programs of CUPS and the basic programs in its path";
    outcome = {
      package = package_name discovery_service.invocation.program;
      path = map package_file (
        builtins.filter builtins.isString (
          builtins.split ":" discovery_service.invocation.environment.PATH
        )
      );
    };
    expectation = {
      package = "cups-browsed";
      path = [
        "/bin"
        "/bin"
      ];
    };
  }
  {
    name = "a machine that opens its firewall admits the port of CUPS over TCP";
    outcome = map openings [
      { }
      { settings.firewall = "opening"; }
    ];
    expectation = [
      [ ]
      [
        {
          protocol = "transmission_control_protocol";
          port = 631;
        }
      ]
    ];
  }
  {
    name = "the bus and the authorization receive the policies of the helper";
    outcome = {
      message_bus =
        map package_name
          (received_value { } "services.message_bus").providers;
      authorization =
        map store_name
          (received_value { } "security.authorization").providers;
    };
    expectation = {
      message_bus = [
        "cups"
        "cups-pk-helper"
        "colord"
      ];
      authorization = [
        "cups-pk-helper-0.2.6"
        "colord-1.4.8"
      ];
    };
  }
  {
    name = "the devices receive the drivers as packages of rules";
    outcome = {
      default =
        map package_name
          (received_value { } "hardware.devices").rules.derivations;
      stated =
        map package_name
          (received_value { settings.drivers = [ driver ]; } "hardware.devices")
          .rules.derivations;
    };
    expectation = {
      default = [ "hplip" ];
      stated = [ "driver" ];
    };
  }
  {
    name = "the login of the print server requests no session";
    outcome = (received_value { } "security.authentication.stack").services;
    expectation = [
      {
        name = "cups";
        session = null;
      }
    ];
  }
  {
    name = "the kernel refuses the module of the printer port of USB";
    outcome = (received_value { } "startup.kernel").modules.refusals;
    expectation = [ "usblp" ];
  }
  {
    name = "the hierarchy states the account of the server and no group of trust";
    outcome = {
      groups = (hierarchy { }).groups or [ ];
      inherit (hierarchy { }) service_accounts;
    };
    expectation = {
      groups = [ ];
      service_accounts = [
        {
          name = "cups";
          groups = [ "lp" ];
        }
        {
          name = "colord";
          home = "/var/lib/colord";
        }
      ];
    };
  }
  {
    name = "the hierarchy states the directories of state, cache and spool";
    outcome = map (directory: directory.path) (hierarchy { }).directories;
    expectation = [
      "/var/lib/cups"
      "/var/cache/cups"
      "/var/spool/cups"
      "/run/cups"
    ];
  }
  {
    name = "the hierarchy installs the server, its programs and the browser";
    outcome = {
      plain = map package_name (hierarchy { }).programs;
      discovering =
        map package_name
          (hierarchy { service_discovery = discovery; }).programs;
    };
    expectation = {
      plain = [
        "cups"
        "cups-progs"
        "cups-pk-helper"
      ];
      discovering = [
        "cups"
        "cups-progs"
        "cups-pk-helper"
        "cups-browsed"
      ];
    };
  }
  {
    name = "the data directory of CUPS is the one of its programs";
    outcome = map (variable: {
      inherit (variable) name;
      package = package_name variable.value;
      file = package_file variable.value;
    }) (hierarchy { }).session_variables;
    expectation = [
      {
        name = "CUPS_DATADIR";
        package = "cups-progs";
        file = "/share/cups";
      }
    ];
  }
  {
    name = "the configuration is a directory at /etc/cups";
    outcome =
      let
        file = head (hierarchy { }).configuration_files;
      in
      {
        inherit (file) path;
        source = package_name file.source;
        directory = package_file file.source;
      };
    expectation = {
      path = "/etc/cups";
      source = "cups-configuration";
      directory = "/etc/cups";
    };
  }
  {
    name = "the transition rebuilds the links of the server root";
    outcome = {
      inherit (transition_step) name predecessors;
      package = package_name transition_step.invocation.program;
      file = package_file transition_step.invocation.program;
    };
    expectation = {
      name = "cups_server_root";
      predecessors = [ "activation" ];
      package = "cups-server-root";
      file = "/bin/cups-server-root";
    };
  }
  {
    name = "every choice of the print server changes the configuration";
    outcome = [
      (configuration_change { printing.addresses.server = [ "0.0.0.0:631" ]; })
      (configuration_change { printing.addresses.clients = [ "10.0.0.0/8" ]; })
      (configuration_change { printing.browsing = "inactivity"; })
      (configuration_change { printing.default_sharing = "network"; })
      (configuration_change { service_discovery = discovery; })
      (configuration_change { settings.drivers = [ driver ]; })
    ];
    expectation = [
      true
      true
      true
      true
      true
      true
    ];
  }
  {
    name = "the language and the paper of the locale reach the configuration";
    outcome = {
      locale = configuration_change { locale = german_locale; };
      paper =
        locale_source german_locale { }
        != locale_source (machine_locale "de_DE.UTF-8" "letter") { };
      language =
        locale_source german_locale { }
        != locale_source (machine_locale "en_GB.UTF-8" "a4") { };
      codeset =
        locale_source german_locale { }
        == locale_source (machine_locale "de_DE" "a4") { };
    };
    expectation = {
      locale = true;
      paper = true;
      language = true;
      codeset = true;
    };
  }
  {
    name = "an exception of the paper replaces the paper of the locale";
    outcome =
      locale_source german_locale { locale.paper = "letter"; }
      == locale_source (machine_locale "de_DE.UTF-8" "letter") { };
    expectation = true;
  }
  {
    name = "an exception that declines the locale keeps the configuration without it";
    outcome =
      locale_source german_locale { locale.presence = "absence"; }
      == configuration_source { };
    expectation = true;
  }
  {
    name = "an exception of the locale without a locale is an error";
    outcome =
      map (concern_error: concern_error.variant)
        (outcome { printing.locale.paper = "a4"; }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "the same choices yield the same configuration";
    outcome =
      configuration_source { printing.browsing = "inactivity"; }
      == configuration_source { printing.browsing = "inactivity"; };
    expectation = true;
  }
  {
    name = "a firewall state beside closure and opening is refused";
    outcome = setting_variants { firewall = "open"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a driver that is a text is refused";
    outcome = setting_variants { drivers = [ "hplip" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that cups does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the server trusts root alone and logs to the log of its service";
    outcome = filter cups_files_line cups_files_lines;
    expectation = [
      "SystemGroup root"
      "AccessLog stderr"
      "ErrorLog stderr"
      "PageLog stderr"
    ];
  }
  {
    name = "the helper of the policies waits for the bus and for the socket of the print server";
    outcome =
      let
        helper = elemAt (received_value { } "startup.init").services 2;
      in
      {
        dependencies = map (port: port.key) helper.dependencies;
        program = package_name helper.invocation.program;
      };
    expectation = {
      dependencies = [ "flavors.(flavor).services.message_bus" ];
      program = "cups-pk-helper-start";
    };
  }
  {
    name = "the print server waits ten seconds at most for the color manager and starts without it";
    outcome = plan_summary (service_plan 0);
    expectation = {
      name = "cups-start";
      steps = [
        {
          name = "color_manager";
          time_bound.milliseconds = 10000;
        }
      ];
      handoff = "cupsd";
      rescue = "cupsd";
    };
  }
  {
    name = "the helper of the policies waits ten seconds at most for the socket of the server";
    outcome = plan_summary (service_plan 2);
    expectation = {
      name = "cups-pk-helper-start";
      steps = [
        {
          name = "server_socket";
          time_bound.milliseconds = 10000;
        }
      ];
      handoff = "cups-pk-helper-mechanism";
      rescue = null;
    };
  }
]
