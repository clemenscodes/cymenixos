{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    contribution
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
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) concatStrings optional unique;
  inherit (process) program_step;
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
  directory_step =
    program_step "bus_directory" "${coreutils}/bin/mkdir"
      [
        "--parents"
        "/run/dbus"
      ]
      [ "runtime" ];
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
  reload_step =
    program_step "bus_reload" "${reload_program}/bin/bus-reload"
      [ ]
      [ "activation" ];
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
    program_step "machine_identifier" "${coreutils}/bin/install"
      [
        "--mode=0444"
        "${identifier_file identifier}"
        identifier_path
      ]
      [ "activation" ];
  identifier_generation =
    program_step "machine_identifier" "${dbus}/bin/dbus-uuidgen"
      [
        "--ensure=${identifier_path}"
      ]
      [ "activation" ];
  identifier_step =
    identifier:
    if identifier == null then
      identifier_generation
    else
      identifier_placement identifier;
in
adapter {
  port = ports.flavors.services.message_bus;
  name = "dbus";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  settings = structure "dbus" {
    machine_identifier = structure.field (type.option type.text) {
      default = null;
    };
  };
  implementation =
    { contributions, settings, ... }:
    let
      inherit (settings) machine_identifier;
      provided_packages = contribution.values [ "providers" ] contributions;
      bus_packages = [ dbus ] ++ provided_packages;
      directory_texts = map bus_directories bus_packages;
      accesses = contribution.values [ "access" ] contributions;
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
      session_configuration = callPackage ./session_configuration { };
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
      errors = identifier_errors machine_identifier;
      interface.activation =
        process.invocation "${dbus}/bin/dbus-update-activation-environment"
          [ "--all" ];
      contributions = [
        (contribution ports.flavors.startup.init { services = [ service ]; })
        (contribution ports.flavors.session.account_services {
          services.login = [ session_bus ];
        })
        (contribution ports.flavors.base.hierarchy {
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
          steps.transition = [
            directory_step
            (identifier_step machine_identifier)
            reload_step
          ];
        })
      ];
    };
}
