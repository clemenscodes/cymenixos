{ cymenixos, ... }:
let
  network_wake = cymenixos.tree.families."flavors/network/connection/wake";
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  address_kind = type.enumeration (attrNames address_values);
  address_values = {
    preservation = "preserve";
    permanence = "permanent";
    randomization = "random";
    stability = "stable";
  };
  hardware_address = structure "networkmanager hardware address" {
    ethernet = field address_kind { default = "preservation"; };
    wifi = field address_kind { default = "preservation"; };
    scan_randomization = field type.boolean { default = true; };
  };
  scan_intervals = structure "networkmanager background scan intervals" {
    weak_signal = field duration { };
    strong_signal = field duration { };
  };
  background_scan = structure "networkmanager background scan" {
    threshold = field type.integer { };
    intervals = field scan_intervals { };
  };
  supplicant = structure "networkmanager supplicant" {
    frame_protection =
      field (type.option (type.enumeration (attrNames frame_protection_values)))
        {
          default = null;
        };
    background_scan = field (type.option background_scan) { default = null; };
  };
  frame_protection_value =
    protection:
    if protection == null then "0" else frame_protection_values.${protection};
  frame_protection_values = {
    option = "1";
    requirement = "2";
  };
  key_management_values = {
    pre_shared_key = "wpa-psk";
    simultaneous_peer_authentication = "sae";
  };
  concealment_attributes =
    concealment: if concealment then { hidden = true; } else { };
  interval_seconds = interval: toString (interval.milliseconds / 1000);
  background_scan_lines =
    scan:
    let
      weak_signal = interval_seconds scan.intervals.weak_signal;
      strong_signal = interval_seconds scan.intervals.strong_signal;
      threshold = toString scan.threshold;
    in
    optional (
      scan != null
    ) "bgscan=\"simple:${weak_signal}:${threshold}:${strong_signal}\"";
  addressing_method =
    method: if method == null then "disabled" else addressing_methods.${method};
  addressing_methods = {
    automatic = "auto";
    link_local = "link-local";
    shared = "shared";
  };
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    head
    mapAttrs
    ;
  inherit (cymenixos.packages)
    coreutils
    envsubst
    formats
    gnugrep
    kmod
    lib
    modemmanager
    util-linux
    wireless-regdb
    wpa_supplicant
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatStrings
    filterAttrs
    hasPrefix
    mapAttrsToList
    optional
    optionalAttrs
    ;
  inherit (process) invocation;
  inherit (packages) networkmanager;
  ini = formats.ini { };
  connection_directory = "/run/NetworkManager/system-connections";
  dispatcher_path = "/etc/NetworkManager/dispatcher.d/cable-precedence";
  precedence_name = "network-cable-precedence";
  precedence_presence = _: network: network.cable_precedence;
  connection_value =
    network: if network.automatic_connection then "yes" else "no";
  precedence_line =
    profile_name: network:
    "arrange_profile \"${profile_name}\" \"${connection_value network}\"\n";
  precedence_check = ''
    for event in hostname dns-change connectivity-change; do
      if ! "$target" none "$event"; then
        echo "error: ${precedence_name}: event $event without NetworkManager failed"
        exit 1
      fi
    done
    for event in up down; do
      if "$target" eth0 "$event"; then
        echo "error: ${precedence_name}: event $event without NetworkManager passed"
        exit 1
      fi
    done
  '';
  precedence_text = ''
    case "''${2:-up}" in
      up | down) ;;
      *) exit 0 ;;
    esac
    device_states="$(nmcli --terse --fields TYPE,STATE device status)"
    active_profiles="$(nmcli --get-values NAME connection show --active)"
    connection_field="connection.autoconnect"
    arrange_profile() {
      profile_name="$1"
      declared_connection="$2"
      if grep --quiet --line-regexp "ethernet:connected" <<< "$device_states"; then
        profile_connection="no"
        if grep --quiet --line-regexp --fixed-strings "$profile_name" <<< "$active_profiles"; then
          nmcli connection down id "$profile_name"
        fi
      else
        profile_connection="$declared_connection"
      fi
      stated_connection="$(nmcli --get-values "$connection_field" \
        connection show id "$profile_name")"
      if [ "$stated_connection" != "$profile_connection" ]; then
        nmcli connection modify --temporary id "$profile_name" \
          "$connection_field" "$profile_connection"
      fi
    }
  '';
  state_directory = "/var/lib/NetworkManager";
  device_types = {
    ethernet = [ "ethernet" ];
    wifi = [ "wifi" ];
    wwan = [
      "gsm"
      "cdma"
      "modem"
    ];
  };
  device_exception = type: "except:type:${type}";
  supplicant_configuration_path = "/etc/wpa_supplicant/wpa_supplicant.conf";
  supplicant_capabilities = "+net_admin,+net_raw";
  supplicant_lines =
    stated_supplicant:
    [
      "ctrl_interface=/run/wpa_supplicant/control"
      "ctrl_interface_group=wpa_supplicant"
      "update_config=1"
      "pmf=${frame_protection_value stated_supplicant.frame_protection}"
    ]
    ++ background_scan_lines stated_supplicant.background_scan;
  install_program = "${coreutils}/bin/install";
  mkdir_program = "${coreutils}/bin/mkdir";
  module_loader = "${kmod}/bin/modprobe";
  setpriv_program = "${util-linux}/bin/setpriv";
  resolution_prefix = "-Dresolvconf=";
  retained_flag = flag: !hasPrefix resolution_prefix flag;
  resolution_package =
    resolvconf_program:
    networkmanager.overrideAttrs (previous: {
      mesonFlags = filter retained_flag previous.mesonFlags ++ [
        "${resolution_prefix}${resolvconf_program}"
      ];
    });
  module_invocation = invocation module_loader [ "ctr" ];
  supplicant_directory_invocation =
    path: mode:
    invocation install_program [
      "--directory"
      "--owner=wpa_supplicant"
      "--group=wpa_supplicant"
      "--mode=${mode}"
      path
    ];
  runtime_invocation = supplicant_directory_invocation "/run/wpa_supplicant" "0755";
  client_invocation = supplicant_directory_invocation "/run/wpa_supplicant/client" "0770";
  supplicant_arguments = [
    "--reuid=wpa_supplicant"
    "--regid=wpa_supplicant"
    "--init-groups"
    "--bounding-set=-all,${supplicant_capabilities}"
    "--inh-caps=${supplicant_capabilities}"
    "--ambient-caps=${supplicant_capabilities}"
    "--"
    "${wpa_supplicant}/bin/wpa_supplicant"
    "-s"
    "-u"
    "-Dnl80211,wext"
    "-c"
    supplicant_configuration_path
  ];
  manager_arguments = [
    "--config=/etc/NetworkManager/NetworkManager.conf"
    "--no-daemon"
    "--debug"
  ];
  authorization_port = ports.flavors.security.authorization;
  network_action = name: "org.freedesktop.NetworkManager.${name}";
  connection_realization = action_name: identities: {
    resource_name = "network_connections";
    actions = [ action_name ];
    action_identities = map network_action identities;
  };
  observation_realization = {
    resource_name = "network_connections";
    actions = [ "observe" ];
    messages = [ { destination = "org.freedesktop.NetworkManager"; } ];
  };
  connection_realizations = [
    observation_realization
    (connection_realization "connect" [ "network-control" ])
    (connection_realization "configure" [
      "settings.modify.system"
      "settings.modify.own"
      "enable-disable-network"
      "enable-disable-wifi"
    ])
  ];
  bus_port = ports.flavors.services.message_bus;
  base_services = manager_package: [
    {
      name = "wpa_supplicant";
      log.name = "wpa_supplicant";
      invocation = process.invocation setpriv_program supplicant_arguments;
      dependencies = [ bus_port ];
    }
    {
      name = "network_manager";
      log.name = "network_manager";
      invocation = process.invocation "${manager_package}/bin/NetworkManager" manager_arguments;
      dependencies = [ bus_port ];
      awaited_ports = [ authorization_port ];
    }
    {
      name = "network_manager_dispatcher";
      log.name = "network_manager_dispatcher";
      invocation = process.invocation "${manager_package}/libexec/nm-dispatcher" [
        "--persist"
      ];
      dependencies = [ bus_port ];
    }
  ];
  managed_directories = [
    {
      path = "/etc/NetworkManager/system-connections";
      mode = "0700";
    }
    {
      path = "/run/pppd/lock";
      mode = "0700";
    }
  ];
  modem_service = modem_package: {
    name = "modem_manager";
    log.name = "modem_manager";
    invocation = process.invocation "${modem_package}/bin/ModemManager" [
      "--log-file=/dev/stderr"
    ];
    dependencies = [ bus_port ];
    awaited_ports = [ authorization_port ];
  };
  secret_line = variable: path: ''
    ${variable}="$(cat "${path}")"
    export ${variable}
  '';
  network_lines =
    paths:
    concatStrings (
      map (name: secret_line "wifi_${name}" paths.${name}) (attrNames paths)
    );
  name_server_text = name_server: "${name_server};";
  version_4_addressing =
    addressing:
    let
      fixed = addressing.fixed_address_version_4;
    in
    if fixed == null then
      { method = addressing_method addressing.internet_protocol_version_4; }
    else
      {
        method = "manual";
        address1 = "${fixed.address},${fixed.gateway}";
        dns = concatStringsSep "" (map name_server_text fixed.name_servers);
      };
  wifi_profile =
    profile_name: network:
    ini.generate "${profile_name}.nmconnection" {
      connection = {
        id = profile_name;
        type = "wifi";
        autoconnect = network.automatic_connection;
        autoconnect-priority = network.priority;
      };
      wifi = {
        ssid = if network.name == null then "$wifi_name" else network.name;
        mode = "infrastructure";
      }
      // concealment_attributes network.concealment;
      wifi-security = {
        key-mgmt = key_management_values.${network.key_management};
        psk = "$wifi_passphrase";
      };
      ipv4 = version_4_addressing network.addressing;
      ipv6.method = addressing_method network.addressing.internet_protocol_version_6;
    };
  ethernet_profile =
    profile_name: network:
    ini.generate "${profile_name}.nmconnection" {
      connection = {
        id = profile_name;
        type = "ethernet";
        autoconnect = network.automatic_connection;
        autoconnect-priority = network.priority;
      };
      ipv4 = version_4_addressing network.addressing;
      ipv6.method = addressing_method network.addressing.internet_protocol_version_6;
    };
  ethernet_line =
    profile_name: network:
    let
      profile_path = "${connection_directory}/${profile_name}.nmconnection";
    in
    ''
      install --mode=0600 ${ethernet_profile profile_name network} "${profile_path}"
    '';
  profile_line =
    secret_paths: profile_name: network:
    let
      profile_path = "${connection_directory}/${profile_name}.nmconnection";
      profile_template = wifi_profile profile_name network;
    in
    ''
      ${
        network_lines secret_paths.${profile_name}
      }envsubst < ${profile_template} > "${profile_path}"
    '';
  process_probe = cymenixos.linux.probe {
    name = "network_manager";
    expectation = "NetworkManager running";
    text = "pgrep --quiet --full NetworkManager";
  };
in
adapter {
  port = ports.flavors.network.connection;
  name = "networkmanager";
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  dependencies.realizations = {
    name_resolution = type.realizations "name_resolution" channels.name_resolution;
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "bus"
    "devices"
    "authorization"
    "root"
    "persistence"
    "secrets"
  ];
  required_realizations = [
    "bus"
    "authorization"
    "root"
  ];
  settings = structure "networkmanager" {
    hardware_address = field hardware_address { default = { }; };
    supplicant = field supplicant { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) managed_device_kinds wifi ethernet;
      address = settings.hardware_address;
      supplicant_text = concatStringsSep "\n" (supplicant_lines settings.supplicant);
      supplicant_configuration = writeText "wpa_supplicant.conf" supplicant_text;
      wake = network_wake.wake dependencies.network_interfaces;
      device_exceptions = map device_exception (
        concatMap (kind: device_types.${kind}) managed_device_kinds
      );
      unmanaged_devices = concatStringsSep ";" ([ "*" ] ++ device_exceptions);
      resolution_offers = dependencies.realizations.name_resolution;
      resolution_presence = resolution_offers != [ ];
      resolution_manager = if resolution_presence then "resolvconf" else "file";
      manager_package =
        if resolution_presence then
          resolution_package (head resolution_offers).value.resolvconf_program
        else
          networkmanager;
      configuration = ini.generate "NetworkManager.conf" {
        main = {
          plugins = "keyfile";
          dhcp = "internal";
          dns = "default";
          rc-manager = resolution_manager;
        };
        keyfile = {
          path = "/etc/NetworkManager/system-connections";
          unmanaged-devices = unmanaged_devices;
        };
        logging = {
          audit = false;
          level = "WARN";
        };
        connection = {
          "ethernet.cloned-mac-address" = address_values.${address.ethernet};
          "wifi.cloned-mac-address" = address_values.${address.wifi};
        };
        device = {
          keep-configuration = "no";
          "wifi.scan-rand-mac-address" = address.scan_randomization;
          "wifi.backend" = "wpa_supplicant";
        };
      };
      modem_packages = optional (elem "wwan" managed_device_kinds) modemmanager;
      modem_services = map modem_service modem_packages;
      profile_lines = concatStringsSep "\n" (
        mapAttrsToList (profile_line secret_paths) wifi.networks
        ++ mapAttrsToList ethernet_line ethernet.networks
      );
      secret_reading =
        profile_name: setting: source:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "wifi"
            "networks"
            profile_name
            setting
          ];
          name = "network/wifi/${profile_name}/${setting}";
          inherit source;
        };
      network_readings =
        profile_name: network:
        {
          passphrase = secret_reading profile_name "passphrase" network.passphrase;
        }
        // optionalAttrs (network.secret_name != null) {
          name = secret_reading profile_name "secret_name" network.secret_name;
        };
      secret_readings = mapAttrs network_readings wifi.networks;
      secret_paths = mapAttrs (
        _: readings: mapAttrs (_: reading: reading.path) readings
      ) secret_readings;
      reading_list = concatMap attrValues (attrValues secret_readings);
      secret_offers = map (reading: reading.offer) reading_list;
      secret_errors = concatMap (reading: reading.errors) reading_list;
      precedence_networks = filterAttrs precedence_presence wifi.networks;
      precedence_lines = concatStrings (
        mapAttrsToList precedence_line precedence_networks
      );
      precedence_script = writeShellApplication {
        name = precedence_name;
        runtimeInputs = [
          gnugrep
          manager_package
        ];
        text = precedence_text + precedence_lines;
        derivationArgs.postCheck = precedence_check;
      };
      precedence_program = "${precedence_script}/bin/${precedence_name}";
      precedence_requirement = precedence_networks != { };
      precedence_file = {
        path = dispatcher_path;
        source = precedence_program;
        mode = "0755";
      };
      precedence_files = optional precedence_requirement precedence_file;
      reload_lines =
        if precedence_requirement then
          ''
            nmcli connection reload
            ${dispatcher_path}
          ''
        else
          ''
            nmcli connection reload
          '';
      profile_script = writeShellApplication {
        name = "ensure-network-profiles";
        runtimeInputs = [
          envsubst
          coreutils
          manager_package
        ];
        text = ''
          umask 0177
          mkdir --parents "${connection_directory}"
          ${profile_lines}
          if nmcli general status > /dev/null 2>&1; then
            ${reload_lines}
          fi
        '';
      };
      state_directories = [
        state_directory
        "/var/lib/misc"
      ];
      profile_program = "${profile_script}/bin/ensure-network-profiles";
      profile_invocation = invocation profile_program [ ];
      profile_presence = wifi.networks != { } || ethernet.networks != { };
      profile_invocations = optional profile_presence profile_invocation;
      state_arguments = [ "--parents" ] ++ state_directories;
      state_invocation = invocation mkdir_program state_arguments;
    in
    {
      errors = secret_errors;
      interface.wired_fixed_address = cymenixos.network.wired_fixed_address node.ethernet.networks;
      interface.realization = {
        probes = [ { probes = [ process_probe ]; } ];
        secrets = [ { secrets = secret_offers; } ];
        services = [
          {
            services = base_services manager_package ++ modem_services;
            phases.shutdown = wake.invocations;
          }
        ];
        bus = [
          {
            providers = [
              manager_package
              wpa_supplicant
            ]
            ++ modem_packages;
          }
        ];
        devices = [
          {
            rules.derivations = [ manager_package ] ++ modem_packages;
            rules.files = wake.rule_files;
          }
        ];
        authorization = [
          {
            providers = [
              manager_package
            ]
            ++ modem_packages;
            realizations = connection_realizations;
          }
        ];
        root = [
          {
            programs = [
              manager_package
              wpa_supplicant
              wireless-regdb
            ]
            ++ modem_packages;
            service_accounts = [ { name = "wpa_supplicant"; } ];
            directories = managed_directories;
            configuration_files = [
              {
                path = "/etc/NetworkManager/NetworkManager.conf";
                source = "${configuration}";
              }
              {
                path = supplicant_configuration_path;
                source = "${supplicant_configuration}";
              }
            ]
            ++ precedence_files;
            phases.transition = [
              state_invocation
              module_invocation
              runtime_invocation
              client_invocation
            ]
            ++ profile_invocations
            ++ wake.invocations;
          }
        ];
        persistence = [
          {
            directories = [
              {
                path = state_directory;
                mode = "0755";
              }
            ];
          }
        ];
      };
    };
}
