{
  core,
  ports,
  packages,
  ...
}:
let
  addressing_methods = {
    automatic = "auto";
    link_local = "link-local";
    shared = "shared";
    disabled = "disabled";
  };
  inherit (builtins)
    concatStringsSep
    elem
    ;
  inherit (packages)
    coreutils
    envsubst
    formats
    kmod
    lib
    modemmanager
    networkmanager
    util-linux
    wireless-regdb
    wpa_supplicant
    writeShellApplication
    writeText
    ;
  inherit (lib) mapAttrsToList optional;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  inherit (process) program_step;
  ini = formats.ini { };
  connection_directory = "/run/NetworkManager/system-connections";
  state_directory = "/var/lib/NetworkManager";
  device_exception = kind: "except:type:${kind}";
  supplicant_configuration_path = "/etc/wpa_supplicant/wpa_supplicant.conf";
  supplicant_capabilities = "+net_admin,+net_raw";
  supplicant_lines = [
    "ctrl_interface=/run/wpa_supplicant/control"
    "ctrl_interface_group=wpa_supplicant"
    "update_config=1"
    "pmf=1"
    "bgscan=\"simple:30:-70:3600\""
  ];
  supplicant_text = concatStringsSep "\n" supplicant_lines;
  supplicant_configuration = writeText "wpa_supplicant.conf" supplicant_text;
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
  ];
  base_services = [
    {
      name = "wpa_supplicant";
      log.name = "wpa_supplicant";
      invocation = process.invocation setpriv_program supplicant_arguments;
    }
    {
      name = "network_manager";
      log.name = "network_manager";
      invocation = process.invocation manager_program manager_arguments;
    }
    {
      name = "network_manager_dispatcher";
      log.name = "network_manager_dispatcher";
      invocation = process.invocation dispatcher_program [ "--persist" ];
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
    invocation = process.invocation "${modem_package}/bin/ModemManager" [ ];
  };
  wifi_profile =
    profile_name: network:
    ini.generate "${profile_name}.nmconnection" {
      connection = {
        id = profile_name;
        type = "wifi";
        autoconnect = true;
        autoconnect-priority = network.priority;
      };
      wifi = {
        ssid = network.name;
        mode = "infrastructure";
      };
      wifi-security = {
        key-mgmt = "wpa-psk";
        psk = "$wifi_passphrase";
      };
      ipv4.method =
        addressing_methods.${network.addressing.internet_protocol_version_4};
      ipv6.method =
        addressing_methods.${network.addressing.internet_protocol_version_6};
    };
  profile_line =
    profile_name: network:
    let
      profile_path = "${connection_directory}/${profile_name}.nmconnection";
      profile_template = wifi_profile profile_name network;
    in
    ''
      wifi_passphrase="$(cat "${network.passphrase_file}")"
      export wifi_passphrase
      envsubst < ${profile_template} > "${profile_path}"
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
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      inherit (node) managed_device_kinds wifi;
      device_exceptions = map device_exception managed_device_kinds;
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
          "ethernet.cloned-mac-address" = "preserve";
          "wifi.cloned-mac-address" = "preserve";
        };
        device = {
          "wifi.scan-rand-mac-address" = true;
          "wifi.backend" = "wpa_supplicant";
        };
      };
      modem_packages = optional (elem "wwan" managed_device_kinds) modemmanager;
      modem_services = map modem_service modem_packages;
      profile_lines = concatStringsSep "\n" (
        mapAttrsToList profile_line wifi.networks
      );
      secret_lines =
        if wifi.secret_file == null then
          ""
        else
          ''
            while IFS='=' read -r name value; do
              if [ -n "$name" ]; then
                export "$name=$value"
              fi
            done < "${wifi.secret_file}"
          '';
      profile_script = writeShellApplication {
        name = "ensure-wifi-profiles";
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
          if nmcli general status > /dev/null; then
            nmcli connection reload
          fi
        '';
      };
      state_directories = [
        state_directory
        "/var/lib/misc"
      ];
      profile_program = "${profile_script}/bin/ensure-wifi-profiles";
      profile_step =
        program_step "network_manager_profiles" profile_program
          [ ]
          [
            "activation"
          ];
      profile_steps = optional (wifi.networks != { }) profile_step;
      state_arguments = [ "--parents" ] ++ state_directories;
      state_step =
        program_step "network_manager_state" mkdir_program state_arguments
          [ "activation" ];
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = base_services ++ modem_services;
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
        })
        (contribution ports.flavors.security.authorization {
          providers = [
            networkmanager
          ]
          ++ modem_packages;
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
          ++ profile_steps;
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
