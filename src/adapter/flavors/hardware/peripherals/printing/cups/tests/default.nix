{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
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
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  document_cymenixos = cymenixos // {
    linux = cymenixos.linux // {
      invocation_program = cymenixos.linux.invocation_program // {
        executable = toJSON;
      };
    };
  };
  document_cups = import ../. { cymenixos = document_cymenixos; };
  document_services =
    (document_cups.implementation {
      node = printing_node { };
      settings = filling {
        type = cups.settings;
        value = { };
      };
      dependencies = {
        service_discovery = null;
        locale = null;
      };
    }).interface.realization;
  init_services = (head document_services.services).services;
  service_program =
    index:
    fromJSON (
      unsafeDiscardStringContext (elemAt init_services index).invocation.program
    );
  program_name = invocation: baseNameOf invocation.program;
  invocation_summary = invocation: {
    program = baseNameOf invocation.program;
    inherit (invocation.retry) time_bound;
  };
  program_summary = program: {
    inherit (program) name;
    invocations = map invocation_summary program.invocations;
    handoff = program_name program.handoff;
    rescue = if program ? rescue then program_name program.rescue else null;
  };
  received_value =
    arguments: channel: head (outcome arguments).interface.realization.${channel};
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
      init = received_value arguments "services";
    in
    map (service: service.name) init.services;
  server = head (received_value { } "services").services;
  discovering_services =
    (received_value { service_discovery = discovery; } "services").services;
  discovery_service = elemAt discovering_services 3;
  firewall = arguments: received_value arguments "firewall";
  openings = arguments: (firewall arguments).openings;
  root_work = arguments: received_value arguments "root";
  transition_invocations = (root_work { }).phases.transition;
  transition_invocation = head transition_invocations;
  configuration_source =
    arguments: (head (root_work arguments).configuration_files).source;
  configuration_change =
    arguments: configuration_source { } != configuration_source arguments;
  machine_locale = language_tag: paper: {
    inherit language_tag paper;
    archive = "/usr/lib/locale/locale-archive";
  };
  german_locale = machine_locale "de_DE.UTF-8" "a4";
  locale_source =
    locale: settings:
    configuration_source {
      inherit locale settings;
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
    name = "cups offers its realization in nine channels of the interface linux";
    outcome = attrNames (outcome { }).interface.realization;
    expectation = [
      "authentication"
      "authorization"
      "bus"
      "devices"
      "drivers"
      "firewall"
      "probes"
      "root"
      "services"
    ];
  }
  {
    name = "cups retains the firewall closed and the drivers of HP by default";
    outcome = {
      inherit (default_settings.firewall) opening;
      drivers = map package_name default_settings.drivers;
    };
    expectation = {
      opening = false;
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
    name = "the print server waits for the bus";
    outcome = {
      program = program_name server.invocation;
      dependencies = map (port: port.key) server.dependencies;
    };
    expectation = {
      program = "cupsd";
      dependencies = [ "flavors.(flavor).services.message_bus" ];
    };
  }
  {
    name = "the color manager runs as its own account with its state";
    outcome =
      let
        color = elemAt (received_value { } "services").services 1;
      in
      {
        arguments = map argument_text color.invocation.arguments;
        state = map (
          invocation: package_name invocation.program
        ) transition_invocations;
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
        "cups-server-root"
        "coreutils"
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
      { settings.firewall.opening = true; }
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
      message_bus = map package_name (received_value { } "bus").providers;
      authorization = map store_name (received_value { } "authorization").providers;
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
      default = map package_name (received_value { } "devices").rules.derivations;
      stated =
        map package_name
          (received_value { settings.drivers = [ driver ]; } "devices").rules.derivations;
    };
    expectation = {
      default = [ "hplip" ];
      stated = [ "driver" ];
    };
  }
  {
    name = "the login of the print server requests no session";
    outcome = (received_value { } "authentication").services;
    expectation = [
      {
        name = "cups";
        purpose = "confirmation";
        session = null;
      }
    ];
  }
  {
    name = "the kernel refuses the module of the printer port of USB";
    outcome = (received_value { } "drivers").modules.refusals;
    expectation = [ "usblp" ];
  }
  {
    name = "the root states the account of the server and no group of trust";
    outcome = {
      groups = (root_work { }).groups or [ ];
      inherit (root_work { }) service_accounts;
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
    name = "the root states the directories of state, cache and spool";
    outcome = map (directory: directory.path) (root_work { }).directories;
    expectation = [
      "/var/lib/cups"
      "/var/cache/cups"
      "/var/spool/cups"
      "/run/cups"
    ];
  }
  {
    name = "the root installs the server, its programs and the browser";
    outcome = {
      plain_programs = map package_name (root_work { }).programs;
      discovering =
        map package_name
          (root_work { service_discovery = discovery; }).programs;
    };
    expectation = {
      plain_programs = [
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
    }) (root_work { }).session_variables;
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
        file = head (root_work { }).configuration_files;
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
      package = package_name transition_invocation.program;
      file = package_file transition_invocation.program;
    };
    expectation = {
      package = "cups-server-root";
      file = "/bin/cups-server-root";
    };
  }
  {
    name = "every choice of the print server changes the configuration";
    outcome = [
      (configuration_change { printing.addresses.server = [ "0.0.0.0:631" ]; })
      (configuration_change { printing.addresses.clients = [ "10.0.0.0/8" ]; })
      (configuration_change { printing.browsing = false; })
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
    name = "an exception that declines the locale retains the configuration without it";
    outcome =
      locale_source german_locale { locale = null; } == configuration_source { };
    expectation = true;
  }
  {
    name = "an exception of the locale without a locale is an error";
    outcome =
      map (concern_error: concern_error.variant)
        (outcome { settings.locale.paper = "a4"; }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "cups retains the loopback and browses where the port states neither";
    outcome =
      configuration_source { } == configuration_source {
        printing = {
          addresses = {
            server = [ "127.0.0.1:631" ];
            clients = [ "127.0.0.1" ];
          };
          browsing = true;
        };
      };
    expectation = true;
  }
  {
    name = "cups reads the locale of the machine and the discovery of names";
    outcome = attrNames cups.dependencies;
    expectation = [
      "locale"
      "service_discovery"
    ];
  }
  {
    name = "cups states no exception of the locale by default";
    outcome = default_settings.locale.language_tag;
    expectation = null;
  }
  {
    name = "cups may decline the locale of the machine";
    outcome = setting_variants { locale = null; };
    expectation = [ ];
  }
  {
    name = "the same choices yield the same configuration";
    outcome =
      configuration_source { printing.browsing = false; }
      == configuration_source { printing.browsing = false; };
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
        helper = elemAt (received_value { } "services").services 2;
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
    name = "the helper of the policies waits ten seconds at most for the socket of the server";
    outcome = program_summary (service_program 2);
    expectation = {
      name = "cups-pk-helper-start";
      invocations = [
        {
          program = "test";
          time_bound.milliseconds = 10000;
        }
      ];
      handoff = "cups-pk-helper-mechanism";
      rescue = null;
    };
  }
  {
    name = "the color manager is ready once it owns its name on the bus";
    outcome = (elemAt init_services 1).readiness;
    expectation = {
      variant = "bus_name";
      bus_name = "org.freedesktop.ColorManager";
    };
  }
]
