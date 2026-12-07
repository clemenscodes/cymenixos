{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (cymenixos.packages)
    buildEnv
    callPackage
    coreutils
    cups-browsed
    cups-filters
    ghostscript
    hplip
    lib
    libcupsfilters
    linkFarm
    samba
    writeShellApplication
    writeText
    xdg-utils
    ;
  inherit (lib) concatMapStrings concatMapStringsSep optional;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  cups = cymenixos.packages.cups.out;
  cups-pk-helper = callPackage ./helper { };
  browsing_texts = {
    activity = "Yes";
    inactivity = "No";
  };
  sharing_texts = {
    machine = "No";
    network = "Yes";
  };
  listen_line = address: "Listen ${address}\n";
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
  server_root_step =
    process.program_step "cups_server_root"
      "${server_root_program}/bin/cups-server-root"
      [ ]
      [ "activation" ];
  server_invocation = process.invocation "${cups}/sbin/cupsd" [
    "-f"
    "-c"
    "/etc/cups/cupsd.conf"
    "-s"
    "/etc/cups/cups-files.conf"
  ];
  server_services = [
    {
      name = "cups";
      log.name = "cups";
      invocation = server_invocation;
    }
    {
      name = "cups-pk-helper";
      log.name = "cups-pk-helper";
      invocation = process.invocation "${helper_start}/bin/cups-pk-helper-start" [ ];
      dependencies = [ ports.flavors.services.message_bus ];
    }
  ];
  helper_start = writeShellApplication {
    name = "cups-pk-helper-start";
    runtimeInputs = [ coreutils ];
    text = ''
      until [ -S /run/cups/cups.sock ]; do
        sleep 0.1
      done
      exec ${cups-pk-helper}/libexec/cups-pk-helper-mechanism
    '';
  };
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
  firewall_states = type.enumeration [
    "closure"
    "opening"
  ];
  firewall_opening = {
    protocol = "transmission_control_protocol";
    port = 631;
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.printing;
  name = "cups";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.hardware.devices
    ports.flavors.security.authentication.stack
    ports.flavors.security.authorization
    ports.flavors.startup.kernel
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  dependencies = {
    service_discovery = type.option (
      type.adapter ports.flavors.network.names.discovery
    );
  };
  settings = structure "cups" {
    drivers = field (type.list type.derivation) {
      default = [ hplip ];
    };
    firewall = field firewall_states { default = "closure"; };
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
      inherit (node) addresses;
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

        Browsing ${browsing_texts.${node.browsing}}

        WebInterface Yes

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
      firewall_presence = settings.firewall == "opening";
      openings = optional firewall_presence firewall_opening;
      state_directories = [
        { path = "/var/lib/cups"; }
        { path = "/var/cache/cups"; }
        { path = "/var/spool/cups"; }
        { path = "/run/cups"; }
      ];
    in
    {
      contributions = [
        (contribution ports.flavors.network.protection.firewall {
          inherit openings;
        })
        (contribution ports.flavors.startup.init { inherit services; })
        (contribution ports.flavors.services.message_bus {
          providers = [
            cups
            cups-pk-helper
          ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.derivations = drivers;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [
            {
              name = "cups";
              session = null;
            }
          ];
        })
        (contribution ports.flavors.security.authorization {
          providers = [
            cups-pk-helper
          ];
        })
        (contribution ports.flavors.startup.kernel {
          blacklisted_modules = [ "usblp" ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            cups
            cups_programs
            xdg-utils
            cups-pk-helper
          ]
          ++ discovery_packages;
          service_accounts = [
            {
              name = "cups";
              groups = [ "lp" ];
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
          steps.transition = [ server_root_step ];
        })
      ];
    };
}
