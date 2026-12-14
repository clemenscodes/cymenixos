{ cymenixos, ... }:
let
  inherit (builtins)
    head
    mapAttrs
    readFile
    replaceStrings
    split
    ;
  inherit (cymenixos.packages)
    buildEnv
    callPackage
    colord
    coreutils
    cups-browsed
    cups-filters
    ghostscript
    hplip
    lib
    libcupsfilters
    linkFarm
    samba
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    concatMapStringsSep
    defaultTo
    optional
    optionalString
    ;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.linux) invocation_program;
  cups = cymenixos.packages.cups.out;
  cups-pk-helper = callPackage ./helper { };
  browsing_text = browsing: if browsing then "Yes" else "No";
  fallback_addresses = {
    server = [ "127.0.0.1:631" ];
    clients = [ "127.0.0.1" ];
  };
  fallback_browsing = true;
  address_value = name: defaultTo fallback_addresses.${name};
  sharing_texts = {
    machine = "No";
    network = "Yes";
  };
  listen_line = address: "Listen ${address}\n";
  locale_lines =
    locale:
    let
      language = head (split "[.@]" locale.language_tag);
    in
    ''
      DefaultLanguage ${language}

      DefaultPaperSize ${locale.paper}

    '';
  allow_line = address: "  Allow ${address}";
  additional_backends = linkFarm "additional-cups-backends" [
    {
      name = "lib/cups/backend/smb";
      path = "${samba}/bin/smbspool";
    }
    {
      name = "lib/cups/backend/https";
      path = "${cups}/lib/cups/backend/ipp";
    }
  ];
  server_root_program = writeShellApplication {
    name = "cups-server-root";
    runtimeInputs = [ coreutils ];
    text = readFile ./server_root.sh;
  };
  server_root_invocation =
    process.invocation "${server_root_program}/bin/cups-server-root"
      [ ];
  color_account = "colord";
  color_state = "/var/lib/colord";
  color_state_invocation = process.invocation "${coreutils}/bin/install" [
    "--directory"
    "--owner=${color_account}"
    "--mode=0755"
    color_state
    "${color_state}/icc"
  ];
  color_invocation = process.invocation "${util-linux}/bin/setpriv" [
    "--reuid=${color_account}"
    "--regid=${color_account}"
    "--init-groups"
    "--"
    "${colord}/libexec/colord"
  ];
  color_readiness = {
    variant = "bus_name";
    bus_name = "org.freedesktop.ColorManager";
  };
  presence_retry = {
    interval.milliseconds = 100;
    time_bound.milliseconds = 10000;
  };
  server_invocation = process.invocation "${cups}/sbin/cupsd" [
    "-f"
    "-c"
    "/etc/cups/cupsd.conf"
    "-s"
    "/etc/cups/cups-files.conf"
  ];
  socket_check = process.invocation "${coreutils}/bin/test" [
    "-S"
    "/run/cups/cups.sock"
  ];
  socket_wait = socket_check // {
    retry = presence_retry;
  };
  helper_program = "${cups-pk-helper}/libexec/cups-pk-helper-mechanism";
  helper_start_program = invocation_program.executable {
    name = "cups-pk-helper-start";
    invocations = [ socket_wait ];
    handoff = process.invocation helper_program [ ];
  };
  server_services = [
    {
      name = "cups";
      log.name = "cups";
      invocation = server_invocation;
      dependencies = [ ports.flavors.services.message_bus ];
    }
    {
      name = "colord";
      log.name = "colord";
      invocation = color_invocation;
      readiness = color_readiness;
      dependencies = [ ports.flavors.services.message_bus ];
    }
    {
      name = "cups-pk-helper";
      log.name = "cups-pk-helper";
      invocation = process.invocation helper_start_program [ ];
      dependencies = [ ports.flavors.services.message_bus ];
    }
  ];
  discovery_invocation =
    process.invocation "${cups-browsed}/bin/cups-browsed"
      [ ];
  discovery_service = {
    name = "cups-browsed";
    log.name = "cups-browsed";
    invocation = discovery_invocation // {
      environment.PATH = "${cups}/bin:${coreutils}/bin";
    };
  };
  discovery_file = {
    name = "etc/cups/cups-browsed.conf";
    path = writeText "cups-browsed.conf" "";
  };
  file_placeholders = [
    "@cups_programs@"
    "@cups@"
  ];
  firewall = structure "cups firewall" {
    opening = field type.boolean { default = false; };
  };
  firewall_opening = {
    protocol = "transmission_control_protocol";
    port = 631;
  };
  process_probe = cymenixos.linux.probe {
    name = "cups";
    expectation = "cupsd running";
    text = "pgrep --quiet --full cupsd";
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.printing;
  name = "cups";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "firewall"
    "services"
    "bus"
    "devices"
    "authentication"
    "authorization"
    "drivers"
    "root"
  ];
  required_realizations = [
    "bus"
    "authentication"
    "authorization"
    "root"
  ];
  dependencies = {
    service_discovery = type.option (
      type.adapter ports.flavors.network.names.discovery
    );
    locale = type.option (type.adapter ports.flavors.identity.locale);
  };
  settings = structure "cups" {
    drivers = field (type.list type.derivation) {
      default = [ hplip ];
    };
    firewall = field firewall { default = { }; };
    locale = field (type.option cymenixos.region.structures.locale_exception) {
      default = { };
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) drivers;
      addresses = mapAttrs address_value node.addresses;
      browsing = defaultTo fallback_browsing node.browsing;
      locale_concern = cymenixos.concern {
        port = ports.flavors.identity.locale;
        interface = dependencies.locale;
        exception = settings.locale;
        path = [ "locale" ];
      };
      locale = locale_concern.value;
      locale_text = optionalString (locale != null) (locale_lines locale);
      printer_discovery = dependencies.service_discovery != null;
      discovery_packages = optional printer_discovery cups-browsed;
      cups_programs = buildEnv {
        name = "cups-progs";
        paths = [
          cups
          additional_backends
          libcupsfilters
          cups-filters
          ghostscript
        ]
        ++ discovery_packages
        ++ drivers;
        pathsToLink = [
          "/lib"
          "/share/cups"
          "/bin"
        ];
        ignoreCollisions = false;
      };
      listen_lines = concatMapStrings listen_line addresses.server;
      allow_lines = concatMapStringsSep "\n" allow_line addresses.clients;
      policy = readFile ./foreign_code/policy.conf;
      server_configuration = writeText "cupsd.conf" ''
        ${listen_lines}
        Listen /run/cups/cups.sock

        DefaultShared ${sharing_texts.${node.default_sharing}}

        Browsing ${browsing_text browsing}

        ${locale_text}WebInterface Yes

        LogLevel info

        DefaultAuthType Basic

        <Location />
          Order allow,deny
        ${allow_lines}
        </Location>

        <Location /admin>
          Order allow,deny
        ${allow_lines}
        </Location>

        <Location /admin/conf>
          AuthType Basic
          Require user @SYSTEM
          Order allow,deny
        ${allow_lines}
        </Location>

        ${policy}
      '';
      files_template = readFile ./foreign_code/cups-files.conf;
      file_values = [
        "${cups_programs}"
        "${cups}"
      ];
      files_configuration = writeText "cups-files.conf" (
        replaceStrings file_placeholders file_values files_template
      );
      server_files = linkFarm "cups-server-files" (
        [
          {
            name = "etc/cups/cupsd.conf";
            path = server_configuration;
          }
          {
            name = "etc/cups/cups-files.conf";
            path = files_configuration;
          }
          {
            name = "etc/cups/client.conf";
            path = writeText "client.conf" "";
          }
          {
            name = "etc/cups/snmp.conf";
            path = ./foreign_code/snmp.conf;
          }
        ]
        ++ optional printer_discovery discovery_file
      );
      configuration_tree = buildEnv {
        name = "cups-configuration";
        paths = [ server_files ] ++ drivers;
        pathsToLink = [ "/etc/cups" ];
        ignoreCollisions = false;
      };
      discovery_services = optional printer_discovery discovery_service;
      services = server_services ++ discovery_services;
      firewall_presence = settings.firewall.opening;
      openings = optional firewall_presence firewall_opening;
      state_directories = [
        { path = "/var/lib/cups"; }
        { path = "/var/cache/cups"; }
        { path = "/var/spool/cups"; }
        { path = "/run/cups"; }
      ];
    in
    {
      inherit (locale_concern) errors;
      interface.realization = {
        probes = [ { probes = [ process_probe ]; } ];
        firewall = [ { inherit openings; } ];
        services = [ { inherit services; } ];
        bus = [
          {
            providers = [
              cups
              cups-pk-helper
              colord
            ];
          }
        ];
        devices = [ { rules.derivations = drivers; } ];
        authentication = [
          {
            services = [
              {
                name = "cups";
                purpose = "confirmation";
                session = null;
              }
            ];
          }
        ];
        authorization = [
          {
            providers = [
              cups-pk-helper
              colord
            ];
          }
        ];
        drivers = [ { modules.refusals = [ "usblp" ]; } ];
        root = [
          {
            programs = [
              cups
              cups_programs
              cups-pk-helper
            ]
            ++ discovery_packages;
            service_accounts = [
              {
                name = "cups";
                groups = [ "lp" ];
              }
              {
                name = color_account;
                home = color_state;
              }
            ];
            session_variables = [
              {
                name = "CUPS_DATADIR";
                value = "${cups_programs}/share/cups";
              }
            ];
            configuration_files = [
              {
                path = "/etc/cups";
                source = "${configuration_tree}/etc/cups";
              }
            ];
            directories = state_directories;
            phases.transition = [
              server_root_invocation
              color_state_invocation
            ];
          }
        ];
      };
    };
}
