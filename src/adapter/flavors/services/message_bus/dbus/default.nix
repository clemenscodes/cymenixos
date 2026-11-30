{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    elem
    filter
    ;
  inherit (packages)
    callPackage
    coreutils
    dbus
    lib
    writeText
    ;
  inherit (lib) optional unique;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  inherit (process) program_step;
  bus_directories = bus_package: [
    "  <includedir>${bus_package}/share/dbus-1/system.d</includedir>"
    "  <includedir>${bus_package}/etc/dbus-1/system.d</includedir>"
    "  <servicedir>${bus_package}/share/dbus-1/system-services</servicedir>"
  ];
  access_accounts = access: access.accounts;
  access_messages = access: access.messages;
  message_attributes =
    message:
    let
      inherit (message) destination interface member;
      interface_presence = interface != null;
      member_presence = member != null;
      destination_attribute = ''send_destination="${destination}"'';
      interface_attribute = ''send_interface="${interface}"'';
      member_attribute = ''send_member="${member}"'';
      interface_attributes = optional interface_presence interface_attribute;
      member_attributes = optional member_presence member_attribute;
    in
    [ destination_attribute ] ++ interface_attributes ++ member_attributes;
  message_line =
    message:
    let
      attributes = concatStringsSep " " (message_attributes message);
    in
    "    <allow ${attributes}/>";
  account_policy =
    accesses: account:
    let
      account_access = access: elem account access.accounts;
      account_accesses = filter account_access accesses;
      messages = unique (concatMap access_messages account_accesses);
      opening_line = "  <policy user=\"${account}\">";
      policy_lines = [
        opening_line
      ]
      ++ map message_line messages
      ++ [ "  </policy>" ];
    in
    concatStringsSep "\n" policy_lines;
  directory_step =
    program_step "bus_directory" "${coreutils}/bin/mkdir"
      [
        "--parents"
        "/run/dbus"
      ]
      [ "runtime" ];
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
      directory_lines = concatMap bus_directories bus_packages;
      accesses = contribution.values [ "access" ] contributions;
      access_account_names = unique (concatMap access_accounts accesses);
      policy_lines = map (account_policy accesses) access_account_names;
      configuration_lines = directory_lines ++ policy_lines;
      configuration_text = concatStringsSep "\n" configuration_lines;
      configuration = writeText "system.conf" ''
        <!DOCTYPE busconfig PUBLIC
          "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
          "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
        <busconfig>
          <type>system</type>
          <user>messagebus</user>
          <listen>unix:path=/run/dbus/system_bus_socket</listen>
          <auth>EXTERNAL</auth>
          <policy context="default">
            <allow user="*"/>
            <deny own="*"/>
            <deny send_type="method_call"/>
            <allow send_type="signal"/>
            <allow send_requested_reply="true" send_type="method_return"/>
            <allow send_requested_reply="true" send_type="error"/>
            <allow receive_type="method_call"/>
            <allow receive_type="method_return"/>
            <allow receive_type="error"/>
            <allow receive_type="signal"/>
            <allow send_destination="org.freedesktop.DBus"
              send_interface="org.freedesktop.DBus"/>
            <allow send_destination="org.freedesktop.DBus"
              send_interface="org.freedesktop.DBus.Introspectable"/>
            <allow send_destination="org.freedesktop.DBus"
              send_interface="org.freedesktop.DBus.Properties"/>
          </policy>
        ${configuration_text}
        </busconfig>
      '';
      service = {
        name = "dbus";
        log.name = "dbus";
        invocation = process.invocation "${dbus}/bin/dbus-daemon" [
          "--config-file=${configuration}"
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
          ];
        })
      ];
    };
}
