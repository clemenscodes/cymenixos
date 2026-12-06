{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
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
  socket_probe = process.invocation "${coreutils}/bin/test" [
    "-S"
    socket_path
  ];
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
  identifier_step =
    program_step "machine_identifier" "${dbus}/bin/dbus-uuidgen"
      [ "--ensure=/etc/machine-id" ]
      [ "activation" ];
in
adapter {
  port = ports.flavors.services.message_bus;
  name = "dbus";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  implementation =
    { contributions, ... }:
    let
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
              target = "/etc/machine-id";
            }
          ];
          steps.transition = [
            directory_step
            identifier_step
            reload_step
          ];
        })
      ];
    };
}
