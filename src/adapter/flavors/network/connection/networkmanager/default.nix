{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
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
    scan = field (type.enumeration [
      "randomization"
      "permanence"
    ]) { default = "randomization"; };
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
      field (type.enumeration (attrNames frame_protection_values))
        {
          default = "absence";
        };
    background_scan = field (type.option background_scan) { default = null; };
  };
  frame_protection_values = {
    absence = "0";
    option = "1";
    requirement = "2";
  };
  key_management_values = {
    pre_shared_key = "wpa-psk";
    simultaneous_authentication_of_equals = "sae";
  };
  concealment_attributes = {
    broadcast = { };
    concealment.hidden = true;
  };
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
  addressing_methods = {
    automatic = "auto";
    link_local = "link-local";
    shared = "shared";
    disabled = "disabled";
  };
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    replaceStrings
    ;
  inherit (cymenixos.packages)
    coreutils
    envsubst
    formats
    kmod
    lib
    modemmanager
    util-linux
    wireless-regdb
    wpa_supplicant
    writeShellApplication
    writeText
    ;
  inherit (lib) mapAttrsToList optional;
  inherit (process) program_step;
  inherit (packages) networkmanager;
  ini = formats.ini { };
  connection_directory = "/run/NetworkManager/system-connections";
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
      "pmf=${frame_protection_values.${stated_supplicant.frame_protection}}"
    ]
    ++ background_scan_lines stated_supplicant.background_scan;
  install_program = "${coreutils}/bin/install";
  mkdir_program = "${coreutils}/bin/mkdir";
  module_loader = "${kmod}/bin/modprobe";
  setpriv_program = "${util-linux}/bin/setpriv";
  manager_program = "${networkmanager}/bin/NetworkManager";
  dispatcher_program = "${networkmanager}/libexec/nm-dispatcher";
  module_step =
    program_step "counter_mode_module" module_loader
      [ "ctr" ]
      [
        "activation"
      ];
  supplicant_directory_step =
    {
      name,
      path,
      mode,
      predecessors,
    }:
    let
      arguments = [
        "--directory"
        "--owner=wpa_supplicant"
        "--group=wpa_supplicant"
        "--mode=${mode}"
        path
      ];
    in
    program_step name install_program arguments predecessors;
  runtime_step = supplicant_directory_step {
    name = "wireless_runtime";
    path = "/run/wpa_supplicant";
    mode = "0755";
    predecessors = [ "activation" ];
  };
  client_step = supplicant_directory_step {
    name = "wireless_clients";
    path = "/run/wpa_supplicant/client";
    mode = "0770";
    predecessors = [ "wireless_runtime" ];
  };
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
  connection_realizations = [
    (connection_realization "connect" [ "network-control" ])
    (connection_realization "configure" [
      "settings.modify.system"
      "settings.modify.own"
      "enable-disable-network"
      "enable-disable-wifi"
    ])
  ];
  bus_port = ports.flavors.services.message_bus;
  entry_placeholder = name: "(${name})";
  manifest_path = manifest_entry: concatStringsSep "." manifest_entry.path;
  base_services = authorization_ports: [
    {
      name = "wpa_supplicant";
      log.name = "wpa_supplicant";
      invocation = process.invocation setpriv_program supplicant_arguments;
      dependencies = [ bus_port ];
    }
    {
      name = "network_manager";
      log.name = "network_manager";
      invocation = process.invocation manager_program manager_arguments;
      dependencies = [ bus_port ] ++ authorization_ports;
    }
    {
      name = "network_manager_dispatcher";
      log.name = "network_manager_dispatcher";
      invocation = process.invocation dispatcher_program [ "--persist" ];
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
  modem_service = authorization_ports: modem_package: {
    name = "modem_manager";
    log.name = "modem_manager";
    invocation = process.invocation "${modem_package}/bin/ModemManager" [
      "--log-file=/dev/stderr"
    ];
    dependencies = [ bus_port ] ++ authorization_ports;
  };
  passphrase_text =
    passphrase:
    if passphrase.file == null then
      "$" + passphrase.variable
    else
      "$wifi_passphrase";
  passphrase_lines =
    passphrase:
    if passphrase.file == null then
      ""
    else
      ''
        wifi_passphrase="$(cat "${passphrase.file}")"
        export wifi_passphrase
      '';
  name_server_text = name_server: "${name_server};";
  version_4_addressing =
    addressing:
    let
      fixed = addressing.fixed_address_version_4;
    in
    if fixed == null then
      { method = addressing_methods.${addressing.internet_protocol_version_4}; }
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
        autoconnect = network.start == "automatic";
        autoconnect-priority = network.priority;
      };
      wifi = {
        ssid = network.name;
        mode = "infrastructure";
      }
      // concealment_attributes.${network.visibility};
      wifi-security = {
        key-mgmt = key_management_values.${network.key_management};
        psk = passphrase_text network.passphrase;
      };
      ipv4 = version_4_addressing network.addressing;
      ipv6.method =
        addressing_methods.${network.addressing.internet_protocol_version_6};
    };
  ethernet_profile =
    profile_name: network:
    ini.generate "${profile_name}.nmconnection" {
      connection = {
        id = profile_name;
        type = "ethernet";
        autoconnect = network.start == "automatic";
        autoconnect-priority = network.priority;
      };
      ipv4 = version_4_addressing network.addressing;
      ipv6.method =
        addressing_methods.${network.addressing.internet_protocol_version_6};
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
    profile_name: network:
    let
      profile_path = "${connection_directory}/${profile_name}.nmconnection";
      profile_template = wifi_profile profile_name network;
    in
    ''
      ${passphrase_lines network.passphrase}envsubst < ${profile_template} > "${profile_path}"
    '';
in
adapter {
  port = ports.flavors.network.connection;
  name = "networkmanager";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.hardware.devices
    ports.flavors.security.authorization
    ports.flavors.base.hierarchy
    ports.system.storage.persistence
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
      entries,
      manifest,
      ...
    }:
    let
      inherit (node) managed_device_kinds wifi ethernet;
      address = settings.hardware_address;
      supplicant_text = concatStringsSep "\n" (supplicant_lines settings.supplicant);
      supplicant_configuration = writeText "wpa_supplicant.conf" supplicant_text;
      wake = cymenixos.linux.network_wake dependencies.network_interfaces;
      device_exceptions = map device_exception (
        concatMap (kind: device_types.${kind}) managed_device_kinds
      );
      unmanaged_devices = concatStringsSep ";" ([ "*" ] ++ device_exceptions);
      resolution_manager =
        if dependencies.name_resolution == null then "file" else "resolvconf";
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
          "wifi.scan-rand-mac-address" = address.scan == "randomization";
          "wifi.backend" = "wpa_supplicant";
        };
      };
      modem_packages = optional (elem "wwan" managed_device_kinds) modemmanager;
      entry_placeholders = map entry_placeholder (attrNames entries);
      authorization_path =
        replaceStrings entry_placeholders (attrValues entries)
          authorization_port.key;
      manifest_paths = map manifest_path manifest;
      authorization_presence = elem authorization_path manifest_paths;
      authorization_ports = optional authorization_presence authorization_port;
      modem_services = map (modem_service authorization_ports) modem_packages;
      profile_lines = concatStringsSep "\n" (
        mapAttrsToList profile_line wifi.networks
        ++ mapAttrsToList ethernet_line ethernet.networks
      );
      secret_lines =
        if wifi.secret_file == null then
          ""
        else
          ''
            while IFS='=' read -r name value || [ -n "$name" ]; do
              if [ -n "$name" ]; then
                export "$name=$value"
              fi
            done < "${wifi.secret_file}"
          '';
      profile_script = writeShellApplication {
        name = "ensure-network-profiles";
        runtimeInputs = [
          envsubst
          coreutils
          networkmanager
        ];
        text = ''
          umask 0177
          mkdir --parents "${connection_directory}"
          ${secret_lines}
          ${profile_lines}
          if nmcli general status > /dev/null 2>&1; then
            nmcli connection reload
          fi
        '';
      };
      state_directories = [
        state_directory
        "/var/lib/misc"
      ];
      profile_program = "${profile_script}/bin/ensure-network-profiles";
      profile_step =
        program_step "network_manager_profiles" profile_program
          [ ]
          [
            "activation"
          ];
      profile_presence = wifi.networks != { } || ethernet.networks != { };
      profile_steps = optional profile_presence profile_step;
      state_arguments = [ "--parents" ] ++ state_directories;
      state_step =
        program_step "network_manager_state" mkdir_program state_arguments
          [ "activation" ];
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = base_services authorization_ports ++ modem_services;
          shutdown_steps = wake.steps [ ];
        })
        (contribution ports.flavors.services.message_bus {
          providers = [
            networkmanager
            wpa_supplicant
          ]
          ++ modem_packages;
        })
        (contribution ports.flavors.hardware.devices {
          rules.derivations = [ networkmanager ] ++ modem_packages;
          rules.files = wake.rule_files;
        })
        (contribution ports.flavors.security.authorization {
          providers = [
            networkmanager
          ]
          ++ modem_packages;
          realizations = connection_realizations;
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            networkmanager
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
          ];
          steps.transition = [
            state_step
            module_step
            runtime_step
            client_step
          ]
          ++ profile_steps
          ++ wake.steps [ "activation" ];
        })
        (contribution ports.system.storage.persistence {
          directories = [
            {
              path = state_directory;
              mode = "0755";
            }
          ];
        })
      ];
    };
}
