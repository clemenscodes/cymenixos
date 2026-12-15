{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    attrNames
    attrValues
    concatLists
    concatMap
    concatStringsSep
    elem
    filter
    groupBy
    length
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    error
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    callPackage
    coreutils
    dbus
    gnugrep
    lib
    linkFarm
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatStrings
    escapeShellArg
    mapAttrsToList
    optional
    unique
    ;
  foreign_text = name: readFile (./foreign_code + "/${name}");
  filled_text =
    name: replacements:
    replaceStrings (attrNames replacements) (attrValues replacements) (
      foreign_text name
    );
  bus_directories =
    bus_package: filled_text "directories.conf" { "@package@" = "${bus_package}"; };
  access_accounts = access: access.accounts;
  access_messages = access: access.messages;
  attribute =
    name: value:
    filled_text "attribute.conf" {
      "@name@" = name;
      "@value@" = value;
    };
  message_attributes =
    message:
    let
      inherit (message) destination interface member;
      interface_attributes = optional (interface != null) (
        attribute "send_interface" interface
      );
      member_attributes = optional (member != null) (attribute "send_member" member);
    in
    [ (attribute "send_destination" destination) ]
    ++ interface_attributes
    ++ member_attributes;
  message_line =
    message:
    filled_text "message.conf" {
      "@attributes@" = concatStringsSep " " (message_attributes message);
    };
  account_policy =
    accesses: account:
    let
      account_access = access: elem account access.accounts;
      account_accesses = filter account_access accesses;
      messages = unique (concatMap access_messages account_accesses);
    in
    filled_text "policy.conf" {
      "@account@" = account;
      "@messages@" = concatStrings (map message_line messages);
    };
  directory_invocation = process.invocation "${coreutils}/bin/mkdir" [
    "--parents"
    "/run/dbus"
  ];
  socket_path = "/run/dbus/system_bus_socket";
  readiness_program = writeShellApplication {
    name = "bus-readiness";
    runtimeInputs = [ dbus ];
    text = ''
      dbus-send --system --dest=org.freedesktop.DBus --type=method_call --print-reply \
        /org/freedesktop/DBus org.freedesktop.DBus.GetId > /dev/null 2>&1
    '';
  };
  socket_probe = process.invocation "${readiness_program}/bin/bus-readiness" [ ];
  name_presence_program = writeShellApplication {
    name = "bus-name-presence";
    runtimeInputs = [
      dbus
      gnugrep
    ];
    text = ''
      if [ ! -S ${socket_path} ]; then
        exit 1
      fi
      dbus-send --system --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.NameHasOwner "string:$1" |
        grep --quiet "boolean true"
    '';
  };
  name_probe =
    process.invocation "${name_presence_program}/bin/bus-name-presence"
      [ ];
  private_bus_daemon = writeShellApplication {
    name = "private-bus-daemon";
    text = ''
      exec ${dbus}/bin/dbus-daemon --syslog-only "$@"
    '';
  };
  private_bus_program = writeShellApplication {
    name = "private-session-bus";
    runtimeInputs = [ dbus ];
    text = concatStringsSep "\n" [
      "daemon_program=${private_bus_daemon}/bin/private-bus-daemon"
      "configuration_file=${./foreign_code/private_bus.conf}"
      (readFile ./private_session_bus.sh)
    ];
  };
  private_bus =
    process.invocation "${private_bus_program}/bin/private-session-bus"
      [ ];
  session_socket = "bus";
  session_variables.DBUS_SESSION_BUS_ADDRESS = "unix:path=\${XDG_RUNTIME_DIR}/${session_socket}";
  configuration_path = "/etc/dbus-1/system.conf";
  reload_program = writeShellApplication {
    name = "bus-reload";
    runtimeInputs = [ dbus ];
    text = ''
      if [ -S ${socket_path} ]; then
        dbus-send --system --type=method_call --print-reply \
          --dest=org.freedesktop.DBus / org.freedesktop.DBus.ReloadConfig > /dev/null
      fi
    '';
  };
  reload_invocation = process.invocation "${reload_program}/bin/bus-reload" [ ];
  identifier_path = "/etc/machine-id";
  identifier_pattern = "[0-9a-f]{32}";
  identifier_error =
    identifier:
    error.mismatch.type {
      path = [ "machine_identifier" ];
      expectation = "32 hexadecimal digits in lower case";
      finding = identifier;
    };
  identifier_errors =
    identifier:
    if identifier == null || match identifier_pattern identifier != null then
      [ ]
    else
      [ (identifier_error identifier) ];
  identifier_file = identifier: writeText "machine-id" "${identifier}\n";
  identifier_placement =
    identifier:
    process.invocation "${coreutils}/bin/install" [
      "--mode=0444"
      "${identifier_file identifier}"
      identifier_path
    ];
  identifier_generation = process.invocation "${dbus}/bin/dbus-uuidgen" [
    "--ensure=${identifier_path}"
  ];
  argument_text = argument: escapeShellArg argument.text;
  command_text =
    invocation:
    concatStringsSep " " (
      [ (escapeShellArg invocation.program) ]
      ++ map argument_text invocation.arguments
    );
  service_file =
    service:
    let
      file_name = "${service.name}.service";
      text = filled_text "service.service" {
        "@name@" = service.name;
        "@command@" = command_text service.invocation;
      };
    in
    {
      name = file_name;
      path = writeText file_name text;
    };
  record_services =
    record:
    let
      provider_service = service: {
        inherit service;
        provider = record.path;
      };
    in
    map provider_service record.value.session.services;
  entry_name = entry: entry.service.name;
  entry_service = entry: entry.service;
  entry_provider = entry: entry.provider;
  service_collisions =
    name: entries:
    let
      services = unique (map entry_service entries);
      collision = error.collision.offer {
        path = [
          "session"
          "services"
          name
        ];
        providers = map entry_provider entries;
      };
    in
    optional (length services > 1) collision;
  environment_error =
    service:
    error.mismatch.type {
      path = [
        "session"
        "services"
        service.name
        "invocation"
        "environment"
      ];
      expectation = "no environment, which a service file of D-Bus cannot state";
      finding = "an environment";
    };
  environment_presence = service: service.invocation.environment != { };
  identifier_invocation =
    identifier:
    if identifier == null then
      identifier_generation
    else
      identifier_placement identifier;
in
adapter {
  port = ports.flavors.services.message_bus;
  name = "dbus";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.bus = type.realizations "bus" channels.bus;
  realizations = [
    "services"
    "account_services"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "dbus" {
    machine_identifier = structure.field (type.option type.text) {
      default = null;
    };
  };
  implementation =
    {
      dependencies,
      settings,
      ...
    }:
    let
      inherit (settings) machine_identifier;
      offers = dependencies.realizations.bus;
      receptions = cymenixos.linux.offer_values offers;
      provided_packages = field_values [ "providers" ] receptions;
      bus_packages = [ dbus ] ++ provided_packages;
      directory_texts = map bus_directories bus_packages;
      accesses = field_values [ "access" ] receptions;
      access_account_names = unique (concatMap access_accounts accesses);
      policy_texts = map (account_policy accesses) access_account_names;
      configuration = writeText "system.conf" (
        filled_text "system.conf" {
          "@socket@" = socket_path;
          "@configuration@" = concatStrings (directory_texts ++ policy_texts);
        }
      );
      service = {
        name = "dbus";
        log.name = "dbus";
        readiness = {
          variant = "probe";
          probe = socket_probe;
        };
        invocation = process.invocation "${dbus}/bin/dbus-daemon" [
          "--config-file=${configuration_path}"
          "--nofork"
          "--nopidfile"
          "--nosyslog"
        ];
      };
      session_services = unique (
        field_values [
          "session"
          "services"
        ] receptions
      );
      service_entries = concatMap record_services offers;
      named_entries = groupBy entry_name service_entries;
      collision_errors = concatLists (
        mapAttrsToList service_collisions named_entries
      );
      environment_errors = map environment_error (
        filter environment_presence session_services
      );
      service_directory = linkFarm "session-bus-services" (
        map service_file session_services
      );
      session_configuration = callPackage ./session_configuration {
        inherit service_directory;
      };
      session_bus = {
        name = "session_bus";
        invocation = process.invocation "${dbus}/bin/dbus-daemon" [
          "--config-file=/etc/dbus-1/session.conf"
          "--nofork"
          "--nopidfile"
          "--nosyslog"
        ];
      };
    in
    {
      errors =
        identifier_errors machine_identifier ++ collision_errors ++ environment_errors;
      interface.session = {
        activation =
          process.invocation "${dbus}/bin/dbus-update-activation-environment"
            [ "--all" ];
        socket = session_socket;
        variables = session_variables;
        inherit private_bus;
      };
      interface.realization = {
        services = [
          {
            services = [ service ];
            probes.bus_name = name_probe;
          }
        ];
        account_services = [
          {
            services.login = [ session_bus ];
          }
        ];
        root = [
          {
            programs = [ dbus ];
            configuration_files = [
              {
                path = "/etc/dbus-1/session.conf";
                source = "${session_configuration}";
              }
              {
                path = configuration_path;
                source = "${configuration}";
              }
            ];
            service_accounts = [
              {
                name = "messagebus";
                home = "/run/dbus";
              }
            ];
            links = [
              {
                path = "/var/lib/dbus/machine-id";
                target = identifier_path;
              }
            ];
            phases = {
              preparation = [
                directory_invocation
                reload_invocation
              ];
              transition = [ (identifier_invocation machine_identifier) ];
            };
          }
        ];
      };
    };
}
