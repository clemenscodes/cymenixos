{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elem
    filter
    head
    elemAt
    genList
    isString
    match
    parseDrvName
    split
    ;
  inherit (cymenixos) packages;
  inherit (cymenixos.packages.lib) unique;
  node_path = "flavors/network/connection";
  networkmanager = cymenixos.tree.nodes.${node_path}.adapters.networkmanager;
  filled_settings = cymenixos.filling {
    type = networkmanager.settings;
    value = { };
  };
  configuration_lines =
    adapter_settings: path:
    let
      outcome = script_adapter.implementation {
        node = {
          managed_device_kinds = [ "wifi" ];
          wifi = {
            networks = { };
            secret_file = null;
          };
          ethernet.networks = { };
        };
        settings = cymenixos.filling {
          type = networkmanager.settings;
          value = adapter_settings;
        };
        dependencies = {
          name_resolution = null;
          network_interfaces = null;
        };
        contributions = [ ];
        collection = { };
        entries.flavor = "desktop";
        manifest = [ ];
      };
      files =
        (receiver_contribution outcome "flavors.base.hierarchy").configuration_files;
      path_presence = file: file.path == path;
      inherit (head (filter path_presence files)) source;
    in
    filter isString (split "\n" source);
  address_lines =
    adapter_settings:
    let
      address_presence =
        line:
        match "(ethernet|wifi)[.](cloned-mac-address|scan-rand-mac-address)=.*" line
        != null;
    in
    filter address_presence (
      configuration_lines adapter_settings "/etc/NetworkManager/NetworkManager.conf"
    );
  supplicant_lines =
    adapter_settings:
    let
      supplicant_presence = line: match "(pmf|bgscan)=.*" line != null;
    in
    filter supplicant_presence (
      configuration_lines adapter_settings "/etc/wpa_supplicant/wpa_supplicant.conf"
    );
  home_network = {
    name = "home";
    passphrase = {
      file = "/run/secrets/home";
      variable = null;
    };
    key_management = "pre_shared_key";
    visibility = "broadcast";
    start = "automatic";
    priority = 0;
    addressing = {
      internet_protocol_version_4 = "automatic";
      internet_protocol_version_6 = "automatic";
      fixed_address_version_4 = null;
    };
  };
  implementation =
    {
      managed_device_kinds,
      networks,
      manifest,
    }:
    networkmanager.implementation {
      node = {
        inherit managed_device_kinds;
        wifi = {
          inherit networks;
          secret_file = null;
        };
        ethernet.networks = { };
      };
      settings = filled_settings;
      dependencies = {
        name_resolution = null;
        network_interfaces = null;
      };
      contributions = [ ];
      collection = { };
      entries.flavor = "desktop";
      inherit manifest;
      context = { };
    };
  everything = implementation {
    managed_device_kinds = [
      "wwan"
      "wifi"
      "ethernet"
    ];
    networks = { };
    manifest = [ ];
  };
  without_modem = implementation {
    managed_device_kinds = [ "ethernet" ];
    networks = { };
    manifest = [ ];
  };
  with_network = implementation {
    managed_device_kinds = [ "wifi" ];
    networks.home = home_network;
    manifest = [ ];
  };
  authorization_entry = flavor: {
    path = [
      "flavors"
      flavor
      "security"
      "authorization"
    ];
    entry_names = { inherit flavor; };
    adapter_name = "polkit";
  };
  authorization_outcome =
    flavor:
    implementation {
      managed_device_kinds = [ "wwan" ];
      networks = { };
      manifest = [ (authorization_entry flavor) ];
    };
  dependency_key = port: port.key;
  service_dependencies = service: {
    inherit (service) name;
    keys = map dependency_key service.dependencies;
  };
  dependency_table = outcome: map service_dependencies (services outcome);
  bus_key = "flavors.(flavor).services.message_bus";
  authorization_key = "flavors.(flavor).security.authorization";
  manager_service = head (filter manager_presence (services everything));
  manager_presence = service: service.name == "network_manager";
  inherit (cymenixos.packages.lib.generators) toINI;
  script_packages = packages // {
    writeShellApplication = program: "/${program.name}\n${program.text}";
    writeText = name: text: "/${name}\n${text}";
    formats.ini = _: { generate = name: value: "/${name}\n${toINI { } value}"; };
  };
  script_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = script_packages;
    };
  };
  fixed_network = home_network // {
    addressing = home_network.addressing // {
      fixed_address_version_4 = {
        address = "192.168.178.250/24";
        gateway = "192.168.178.1";
        name_servers = [
          "192.168.178.1"
          "9.9.9.9"
        ];
      };
    };
  };
  address_pattern = ".*address1=192.168.178.250/24,192.168.178.1\n.*";
  variable_network = home_network // {
    passphrase = {
      file = null;
      variable = "home_psk";
    };
  };
  profile_program =
    network:
    let
      outcome = script_adapter.implementation {
        node = {
          managed_device_kinds = [ "wifi" ];
          wifi = {
            networks.home = network;
            secret_file = "/run/secrets/wifi";
          };
          ethernet.networks = { };
        };
        settings = filled_settings;
        dependencies = {
          name_resolution = null;
          network_interfaces = null;
        };
        contributions = [ ];
        collection = { };
        entries.flavor = "desktop";
        manifest = [ ];
      };
      steps =
        (receiver_contribution outcome "flavors.base.hierarchy").steps.transition;
      profile_presence = step: step.name == "network_manager_profiles";
    in
    (head (filter profile_presence steps)).invocation.program;
  wired_outcome = script_adapter.implementation {
    node = {
      managed_device_kinds = [ "ethernet" ];
      wifi = {
        networks = { };
        secret_file = null;
      };
      ethernet.networks.wired = {
        start = "automatic";
        priority = 30;
        inherit (home_network) addressing;
      };
    };
    settings = filled_settings;
    dependencies = {
      name_resolution = null;
      network_interfaces = null;
    };
    contributions = [ ];
    collection = { };
    entries.flavor = "desktop";
    manifest = [ ];
  };
  wired_program =
    let
      steps =
        (receiver_contribution wired_outcome "flavors.base.hierarchy").steps.transition;
      profile_presence = step: step.name == "network_manager_profiles";
    in
    (head (filter profile_presence steps)).invocation.program;
  wired_pattern = pattern: match pattern wired_program != null;
  file_pattern = ".*wifi_passphrase=\"[$][(]cat \"/run/secrets/home\"[)]\".*";
  profile_pattern =
    network: pattern: match pattern (profile_program network) != null;
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    outcome: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence outcome.contributions)).value;
  services =
    outcome: (receiver_contribution outcome "flavors.startup.init").services;
  service_name = service: service.name;
  hierarchy = outcome: receiver_contribution outcome "flavors.base.hierarchy";
  authorization =
    outcome: receiver_contribution outcome "flavors.security.authorization";
  provider_name = provider: (parseDrvName provider.name).name;
  step_name = step: step.name;
  step_names = outcome: map step_name (hierarchy outcome).steps.transition;
  argument_text = argument: argument.text;
  transition_steps = outcome: (hierarchy outcome).steps.transition;
  state_step = outcome: head (transition_steps outcome);
  file_path = file: file.path;
  supplicant = head (services everything);
  supplicant_arguments = map argument_text supplicant.invocation.arguments;
  manager_package = head (hierarchy everything).programs;
  manager_flags = concatStringsSep " " manager_package.mesonFlags;
  agent_helper_flag = "-Dpolkit_agent_helper_1=/usr/lib/polkit-1/polkit-agent-helper-1";
  flag_presence = pattern: match ".*${pattern}.*" manager_flags != null;
  input_name = input: (parseDrvName input.name).name;
  input_names = map input_name manager_package.buildInputs;
  input_presence = name: elem name input_names;
  package_references = [
    (receiver_contribution everything "flavors.services.message_bus").providers
    (receiver_contribution everything "flavors.hardware.devices").rules.derivations
    (authorization everything).providers
    (hierarchy everything).programs
  ];
  package_path = references: (head references).drvPath;
in
[
  {
    name = "a networkmanager contributes to six receivers";
    outcome = map receiver_name everything.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.services.message_bus"
      "flavors.hardware.devices"
      "flavors.security.authorization"
      "flavors.base.hierarchy"
      "system.storage.persistence"
    ];
  }
  {
    name = "a networkmanager with wwan runs a modem manager as well";
    outcome = map service_name (services everything);
    expectation = [
      "wpa_supplicant"
      "network_manager"
      "network_manager_dispatcher"
      "modem_manager"
    ];
  }
  {
    name = "a networkmanager without wwan runs no modem manager";
    outcome = map service_name (services without_modem);
    expectation = [
      "wpa_supplicant"
      "network_manager"
      "network_manager_dispatcher"
    ];
  }
  {
    name = "the supplicant of a networkmanager keeps two capabilities";
    outcome = {
      program = baseNameOf supplicant.invocation.program;
      arguments = genList (elemAt supplicant_arguments) 6;
    };
    expectation = {
      program = "setpriv";
      arguments = [
        "--reuid=wpa_supplicant"
        "--regid=wpa_supplicant"
        "--init-groups"
        "--bounding-set=-all,+net_admin,+net_raw"
        "--inh-caps=+net_admin,+net_raw"
        "--ambient-caps=+net_admin,+net_raw"
      ];
    };
  }
  {
    name = "a networkmanager adds its account and its directories, and no group";
    outcome = {
      groups = (hierarchy everything).groups or [ ];
      inherit (hierarchy everything) service_accounts;
      directories =
        map (directory: directory.path)
          (hierarchy everything).directories;
    };
    expectation = {
      groups = [ ];
      service_accounts = [ { name = "wpa_supplicant"; } ];
      directories = [
        "/etc/NetworkManager/system-connections"
        "/run/pppd/lock"
      ];
    };
  }
  {
    name = "a networkmanager installs its two configuration files";
    outcome = map file_path (hierarchy everything).configuration_files;
    expectation = [
      "/etc/NetworkManager/NetworkManager.conf"
      "/etc/wpa_supplicant/wpa_supplicant.conf"
    ];
  }
  {
    name = "a networkmanager without a network writes no profile";
    outcome = step_names everything;
    expectation = [
      "network_manager_state"
      "counter_mode_module"
      "wireless_runtime"
      "wireless_clients"
    ];
  }
  {
    name = "a networkmanager with a network writes its profiles last";
    outcome = step_names with_network;
    expectation = [
      "network_manager_state"
      "counter_mode_module"
      "wireless_runtime"
      "wireless_clients"
      "network_manager_profiles"
    ];
  }
  {
    name = "a profile reads its passphrase from its file into the variable of its key";
    outcome = {
      file = profile_pattern home_network file_pattern;
      key = profile_pattern home_network ".*psk=[$]wifi_passphrase\n.*";
    };
    expectation = {
      file = true;
      key = true;
    };
  }
  {
    name = "a profile with a fixed address of IPv4 names it, its gateway and its name servers";
    outcome = {
      method = profile_pattern fixed_network ".*method=manual\n.*";
      address = profile_pattern fixed_network address_pattern;
      servers = profile_pattern fixed_network ".*dns=192.168.178.1;9.9.9.9;\n.*";
      automatic = profile_pattern home_network ".*[[]ipv4[]]\nmethod=auto\n.*";
    };
    expectation = {
      method = true;
      address = true;
      servers = true;
      automatic = true;
    };
  }
  {
    name = "a profile names the variable of the file of secrets as its key and reads no file";
    outcome = {
      file = profile_pattern variable_network ".*wifi_passphrase=.*";
      key = profile_pattern variable_network ".*psk=[$]home_psk\n.*";
      secrets = profile_pattern variable_network ".*done < \"/run/secrets/wifi\".*";
    };
    expectation = {
      file = false;
      key = true;
      secrets = true;
    };
  }
  {
    name =
      "a wired network is a profile that connects by itself with its priority, written with"
      + " the mode 0600 among the profiles";
    outcome = {
      kind = wired_pattern ".*type=ethernet\n.*";
      connection = wired_pattern ".*autoconnect=true\nautoconnect-priority=30\n.*";
      placement = wired_pattern ".*install --mode=0600 .*wired.nmconnection.*";
    };
    expectation = {
      kind = true;
      connection = true;
      placement = true;
    };
  }
  {
    name = "a networkmanager hands its state to the persistence of the machine";
    outcome =
      (receiver_contribution everything "system.storage.persistence").directories;
    expectation = [
      {
        path = "/var/lib/NetworkManager";
        mode = "0755";
      }
    ];
  }
  {
    name = "a networkmanager creates its directories of state";
    outcome = map argument_text (state_step everything).invocation.arguments;
    expectation = [
      "--parents"
      "/var/lib/NetworkManager"
      "/var/lib/misc"
    ];
  }
  {
    name = "a networkmanager realizes connecting and configuring through its actions of polkit";
    outcome = (authorization everything).realizations;
    expectation = [
      {
        resource_name = "network_connections";
        actions = [ "connect" ];
        action_identities = [ "org.freedesktop.NetworkManager.network-control" ];
      }
      {
        resource_name = "network_connections";
        actions = [ "configure" ];
        action_identities = [
          "org.freedesktop.NetworkManager.settings.modify.system"
          "org.freedesktop.NetworkManager.settings.modify.own"
          "org.freedesktop.NetworkManager.enable-disable-network"
          "org.freedesktop.NetworkManager.enable-disable-wifi"
        ];
      }
    ];
  }
  {
    name = "a networkmanager trusts no group beside the grants";
    outcome = map provider_name (authorization everything).providers;
    expectation = [
      "networkmanager"
      "modemmanager"
    ];
  }
  {
    name = "a networkmanager links no systemd and tracks sessions through elogind";
    outcome = {
      journal = flag_presence "-Dsystemd_journal=false";
      units = flag_presence "-Dsystemdsystemunitdir=no";
      session_tracking = flag_presence "-Dsession_tracking=elogind";
      suspension = flag_presence "-Dsuspend_resume=elogind";
      consolekit = flag_presence "-Dsession_tracking_consolekit=false";
      elogind = input_presence "elogind";
      eudev = input_presence "eudev";
      systemd = input_presence "systemd-minimal";
      systemd_libraries = input_presence "systemd-minimal-libs";
    };
    expectation = {
      journal = true;
      units = true;
      session_tracking = true;
      suspension = true;
      consolekit = true;
      elogind = true;
      eudev = true;
      systemd = false;
      systemd_libraries = false;
    };
  }
  {
    name = "a networkmanager ships no cloud setup for its dispatcher to run";
    outcome = flag_presence "-Dnm_cloud_setup=false";
    expectation = true;
  }
  {
    name = "a networkmanager names paths of the FHS and no path of NixOS";
    outcome = {
      firmware = flag_presence "-Dkernel_firmware_dir=/usr/lib/firmware";
      agent_helper = flag_presence agent_helper_flag;
      nixos = flag_presence "/run/(current-system|wrappers|booted-system)";
    };
    expectation = {
      firmware = true;
      agent_helper = true;
      nixos = false;
    };
  }
  {
    name = "every contribution of a networkmanager names the same NetworkManager";
    outcome = unique (map package_path package_references);
    expectation = [ manager_package.drvPath ];
  }
  {
    name = "network_manager and modem_manager wait for the authorization of their flavor";
    outcome = dependency_table (authorization_outcome "desktop");
    expectation = [
      {
        name = "wpa_supplicant";
        keys = [ bus_key ];
      }
      {
        name = "network_manager";
        keys = [
          bus_key
          authorization_key
        ];
      }
      {
        name = "network_manager_dispatcher";
        keys = [ bus_key ];
      }
      {
        name = "modem_manager";
        keys = [
          bus_key
          authorization_key
        ];
      }
    ];
  }
  {
    name = "a networkmanager waits for no authorization its flavor lacks";
    outcome = {
      absence = dependency_table everything;
      foreign = dependency_table (authorization_outcome "gaming");
    };
    expectation = {
      absence = [
        {
          name = "wpa_supplicant";
          keys = [ bus_key ];
        }
        {
          name = "network_manager";
          keys = [ bus_key ];
        }
        {
          name = "network_manager_dispatcher";
          keys = [ bus_key ];
        }
        {
          name = "modem_manager";
          keys = [ bus_key ];
        }
      ];
      foreign = [
        {
          name = "wpa_supplicant";
          keys = [ bus_key ];
        }
        {
          name = "network_manager";
          keys = [ bus_key ];
        }
        {
          name = "network_manager_dispatcher";
          keys = [ bus_key ];
        }
        {
          name = "modem_manager";
          keys = [ bus_key ];
        }
      ];
    };
  }
  {
    name = "ModemManager logs to its standard error alone, never to the console";
    outcome = map argument_text (elemAt (services everything) 3)
    .invocation.arguments;
    expectation = [ "--log-file=/dev/stderr" ];
  }
  {
    name = "NetworkManager logs to its standard error, which its log records";
    outcome = map argument_text manager_service.invocation.arguments;
    expectation = [
      "--config=/etc/NetworkManager/NetworkManager.conf"
      "--no-daemon"
      "--debug"
    ];
  }
  {
    name = "a networkmanager keeps the hardware address and hides it while it scans";
    outcome = address_lines { };
    expectation = [
      "ethernet.cloned-mac-address=preserve"
      "wifi.cloned-mac-address=preserve"
      "wifi.scan-rand-mac-address=true"
    ];
  }
  {
    name = "a declared hardware address reaches the configuration of NetworkManager";
    outcome = address_lines {
      hardware_address = {
        ethernet = "stability";
        wifi = "randomization";
        scan = "permanence";
      };
    };
    expectation = [
      "ethernet.cloned-mac-address=stable"
      "wifi.cloned-mac-address=random"
      "wifi.scan-rand-mac-address=false"
    ];
  }
  {
    name = "a supplicant protects no frame and scans in no background by default";
    outcome = supplicant_lines { };
    expectation = [ "pmf=0" ];
  }
  {
    name = "a declared protection of frames and background scan reach the supplicant";
    outcome = supplicant_lines {
      supplicant = {
        frame_protection = "option";
        background_scan = {
          threshold = -70;
          intervals = {
            weak_signal.milliseconds = 30000;
            strong_signal.milliseconds = 3600000;
          };
        };
      };
    };
    expectation = [
      "pmf=1"
      "bgscan=\"simple:30:-70:3600\""
    ];
  }
  {
    name = "a profile of WPA3 manages its key by SAE and a concealed network is hidden";
    outcome = {
      key = profile_pattern (
        home_network // { key_management = "simultaneous_authentication_of_equals"; }
      ) ".*key-mgmt=sae\n.*";
      hidden = profile_pattern (
        home_network // { visibility = "concealment"; }
      ) ".*hidden=true\n.*";
      broadcast = profile_pattern home_network ".*hidden=.*";
    };
    expectation = {
      key = true;
      hidden = true;
      broadcast = false;
    };
  }
  {
    name = "a profile connects by itself by default and waits for a hand with a manual start";
    outcome = {
      automatic = profile_pattern home_network ".*autoconnect=true\n.*";
      manual = profile_pattern (
        home_network // { start = "manual"; }
      ) ".*autoconnect=false\n.*";
    };
    expectation = {
      automatic = true;
      manual = true;
    };
  }
]
