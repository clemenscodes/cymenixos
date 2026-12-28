{ cymenixos, fixture }:
let
  inherit (builtins)
    attrNames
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
  connection_node =
    value:
    cymenixos.filling {
      type = cymenixos.tree.nodes.${node_path}.port.settings;
      inherit value;
    };
  filled_settings = cymenixos.filling {
    type = networkmanager.settings;
    value = { };
  };
  resolved_configuration_lines =
    name_resolution: adapter_settings: path:
    let
      outcome = script_adapter.implementation {
        node = connection_node {
          managed_device_kinds = [ "wifi" ];
          wifi = {
            networks = { };
          };
          ethernet.networks = { };
        };
        settings = cymenixos.filling {
          type = networkmanager.settings;
          value = adapter_settings;
        };
        dependencies = {
          secrets = fixture.secret_publications;
          realizations = { inherit name_resolution; };
          network_interfaces = null;
        };
        collection = { };
        entries.flavor = "desktop";
      };
      files = (realization_value outcome "root").configuration_files;
      path_presence = file: file.path == path;
      inherit (head (filter path_presence files)) source;
    in
    filter isString (split "\n" source);
  configuration_lines = resolved_configuration_lines [ ];
  resolvconf_program = "/nix/store/hash-openresolv/bin/resolvconf";
  resolution_offers = [ { value = { inherit resolvconf_program; }; } ];
  resolution_lines =
    stated_resolution:
    let
      manager_presence = line: match "rc-manager=.*" line != null;
    in
    filter manager_presence (
      resolved_configuration_lines stated_resolution { }
        "/etc/NetworkManager/NetworkManager.conf"
    );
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
    passphrase = fixture.secret;
    key_management = "pre_shared_key";
    concealment = false;
    automatic_connection = true;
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
      name_resolution ? [ ],
    }:
    networkmanager.implementation {
      node = connection_node {
        inherit managed_device_kinds;
        wifi = {
          inherit networks;
        };
        ethernet.networks = { };
      };
      settings = filled_settings;
      dependencies = {
        secrets = fixture.secret_publications;
        realizations = { inherit name_resolution; };
        network_interfaces = null;
      };
      collection = { };
      entries.flavor = "desktop";
      context = { };
    };
  everything = implementation {
    managed_device_kinds = [
      "wwan"
      "wifi"
      "ethernet"
    ];
    networks = { };
  };
  resolved_outcome = implementation {
    managed_device_kinds = [ "wifi" ];
    networks = { };
    name_resolution = resolution_offers;
  };
  without_modem = implementation {
    managed_device_kinds = [ "ethernet" ];
    networks = { };
  };
  with_network = implementation {
    managed_device_kinds = [ "wifi" ];
    networks.home = home_network;
  };
  dependency_key = port: port.key;
  service_dependencies = service: {
    inherit (service) name;
    keys = map dependency_key service.dependencies;
    awaited_ports = map dependency_key (service.awaited_ports or [ ]);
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
  profile_program =
    network:
    let
      outcome = script_adapter.implementation {
        node = connection_node {
          managed_device_kinds = [ "wifi" ];
          wifi.networks.home = network;
          ethernet.networks = { };
        };
        settings = filled_settings;
        dependencies = {
          secrets = fixture.secret_publications;
          realizations.name_resolution = [ ];
          network_interfaces = null;
        };
        collection = { };
        entries.flavor = "desktop";
      };
      invocations = (realization_value outcome "root").phases.transition;
    in
    (elemAt invocations 4).program;
  wired_outcome = script_adapter.implementation {
    node = connection_node {
      managed_device_kinds = [ "ethernet" ];
      wifi = {
        networks = { };
      };
      ethernet.networks.wired = {
        automatic_connection = true;
        priority = 30;
        inherit (home_network) addressing;
      };
    };
    settings = filled_settings;
    dependencies = {
      secrets = fixture.secret_publications;
      realizations.name_resolution = [ ];
      network_interfaces = null;
    };
    collection = { };
    entries.flavor = "desktop";
  };
  wired_program =
    let
      invocations = (realization_value wired_outcome "root").phases.transition;
    in
    (elemAt invocations 4).program;
  wired_pattern = pattern: match pattern wired_program != null;
  dispatcher_path = "/etc/NetworkManager/dispatcher.d/cable-precedence";
  precedence_outcome =
    networks:
    script_adapter.implementation {
      node = connection_node {
        managed_device_kinds = [
          "wifi"
          "ethernet"
        ];
        wifi = { inherit networks; };
        ethernet.networks.wired.priority = 30;
      };
      settings = filled_settings;
      dependencies = {
        secrets = fixture.secret_publications;
        realizations.name_resolution = [ ];
        network_interfaces = null;
      };
      collection = { };
      entries.flavor = "desktop";
    };
  dispatcher_files =
    networks:
    let
      files =
        (realization_value (precedence_outcome networks) "root").configuration_files;
      dispatcher_presence = file: file.path == dispatcher_path;
    in
    filter dispatcher_presence files;
  yielding_network = home_network // {
    cable_precedence = true;
  };
  yielding_files = dispatcher_files {
    home = yielding_network;
    alt_home = home_network // {
      cable_precedence = true;
      automatic_connection = false;
    };
    guest = home_network;
  };
  dispatcher_pattern =
    pattern: match pattern (head yielding_files).source != null;
  yielding_program =
    let
      invocations =
        (realization_value (precedence_outcome { home = yielding_network; }) "root")
        .phases.transition;
    in
    (elemAt invocations 4).program;
  secret_outcome =
    passphrase:
    script_adapter.implementation {
      node = connection_node {
        managed_device_kinds = [ "wifi" ];
        wifi.networks.home = home_network // {
          inherit passphrase;
        };
        ethernet.networks = { };
      };
      settings = filled_settings;
      dependencies = {
        realizations.name_resolution = [ ];
        network_interfaces = null;
        secrets = fixture.secret_publications;
      };
      collection = { };
      entries.flavor = "desktop";
    };
  passphrase_path = "/run/secrets/network/wifi/home/passphrase";
  file_pattern = ".*wifi_passphrase=\"[$][(]cat \"${passphrase_path}\"[)]\".*";
  profile_pattern =
    network: pattern: match pattern (profile_program network) != null;
  realization_value =
    outcome: channel: head outcome.interface.realization.${channel};
  services = outcome: (realization_value outcome "services").services;
  service_name = service: service.name;
  root_work = outcome: realization_value outcome "root";
  authorization = outcome: realization_value outcome "authorization";
  provider_name = provider: (parseDrvName provider.name).name;
  argument_text = argument: argument.text;
  invocation_summary =
    invocation:
    concatStringsSep " " (
      [ (baseNameOf invocation.program) ] ++ map argument_text invocation.arguments
    );
  transition_invocations = outcome: (root_work outcome).phases.transition;
  invocation_summaries =
    outcome: map invocation_summary (transition_invocations outcome);
  state_invocation = outcome: head (transition_invocations outcome);
  supplicant_summary =
    path: mode:
    concatStringsSep " " [
      "install"
      "--directory"
      "--owner=wpa_supplicant"
      "--group=wpa_supplicant"
      "--mode=${mode}"
      path
    ];
  runtime_summary = supplicant_summary "/run/wpa_supplicant" "0755";
  client_summary = supplicant_summary "/run/wpa_supplicant/client" "0770";
  file_path = file: file.path;
  supplicant = head (services everything);
  supplicant_arguments = map argument_text supplicant.invocation.arguments;
  outcome_package = outcome: head (root_work outcome).programs;
  manager_package = outcome_package everything;
  resolved_package = outcome_package resolved_outcome;
  resolution_flag = flag: match "-Dresolvconf=.*" flag != null;
  resolution_flags = filter resolution_flag resolved_package.mesonFlags;
  manager_flags = concatStringsSep " " manager_package.mesonFlags;
  agent_helper_flag = "-Dpolkit_agent_helper_1=/usr/lib/polkit-1/polkit-agent-helper-1";
  flag_presence = pattern: match ".*${pattern}.*" manager_flags != null;
  input_name = input: (parseDrvName input.name).name;
  input_names = map input_name manager_package.buildInputs;
  input_presence = name: elem name input_names;
  package_references = outcome: [
    (realization_value outcome "bus").providers
    (realization_value outcome "devices").rules.derivations
    (authorization outcome).providers
    (root_work outcome).programs
  ];
  package_path = references: (head references).drvPath;
in
[
  {
    name = "the passphrase of a wifi network is a secret at network/wifi/(network)/passphrase";
    outcome = (realization_value (secret_outcome fixture.secret) "secrets").secrets;
    expectation = [
      {
        name = "network/wifi/home/passphrase";
        source = "${fixture.secret}";
        owner = null;
      }
    ];
  }
  {
    name = "a passphrase that no adapter of the secrets claims is an error at its setting";
    outcome = map (
      stated_error: stated_error.path
    ) (secret_outcome fixture.unclaimed_secret).errors;
    expectation = [
      [
        "wifi"
        "networks"
        "home"
        "passphrase"
      ]
    ];
  }
  {
    name = "a networkmanager offers its realization in eight channels";
    outcome = attrNames everything.interface.realization;
    expectation = [
      "authorization"
      "bus"
      "devices"
      "persistence"
      "probes"
      "root"
      "secrets"
      "services"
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
    name = "the supplicant of a networkmanager retains two capabilities";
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
      groups = (root_work everything).groups or [ ];
      inherit (root_work everything) service_accounts;
      directories =
        map (directory: directory.path)
          (root_work everything).directories;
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
    outcome = map file_path (root_work everything).configuration_files;
    expectation = [
      "/etc/NetworkManager/NetworkManager.conf"
      "/etc/wpa_supplicant/wpa_supplicant.conf"
    ];
  }
  {
    name = "a networkmanager without a network writes no profile";
    outcome = invocation_summaries everything;
    expectation = [
      "mkdir --parents /var/lib/NetworkManager /var/lib/misc"
      "modprobe ctr"
      runtime_summary
      client_summary
    ];
  }
  {
    name = "a networkmanager with a network writes its profiles last";
    outcome = invocation_summaries with_network;
    expectation = [
      "mkdir --parents /var/lib/NetworkManager /var/lib/misc"
      "modprobe ctr"
      runtime_summary
      client_summary
      "ensure-network-profiles"
    ];
  }
  {
    name = "a profile reads the written secret of its passphrase into the variable of its key";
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
    name =
      "a wired network is a profile that connects by itself with its priority, written with"
      + " the mode 0600 among the profiles";
    outcome = {
      kind = wired_pattern ".*type=ethernet\n.*";
      connection = wired_pattern ".*autoconnect=true\nautoconnect-priority=30\n.*";
      publication = wired_pattern ".*install --mode=0600 .*wired.nmconnection.*";
    };
    expectation = {
      kind = true;
      connection = true;
      publication = true;
    };
  }
  {
    name = "a networkmanager hands its state to the persistence of the machine";
    outcome = (realization_value everything "persistence").directories;
    expectation = [
      {
        path = "/var/lib/NetworkManager";
        mode = "0755";
      }
    ];
  }
  {
    name = "a networkmanager creates its directories of state";
    outcome = map argument_text (state_invocation everything).arguments;
    expectation = [
      "--parents"
      "/var/lib/NetworkManager"
      "/var/lib/misc"
    ];
  }
  {
    name =
      "a networkmanager realizes observing through its bus, connecting and configuring"
      + " through its actions of polkit";
    outcome = (authorization everything).realizations;
    expectation = [
      {
        resource_name = "network_connections";
        actions = [ "observe" ];
        messages = [ { destination = "org.freedesktop.NetworkManager"; } ];
      }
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
    name = "every realization of a networkmanager names the same NetworkManager";
    outcome = unique (map package_path (package_references everything));
    expectation = [ manager_package.drvPath ];
  }
  {
    name = "a networkmanager without a resolution of names writes resolv.conf itself";
    outcome = resolution_lines [ ];
    expectation = [ "rc-manager=file" ];
  }
  {
    name = "a networkmanager hands its nameservers to the resolvconf program the resolution offers";
    outcome = {
      lines = resolution_lines resolution_offers;
      flags = resolution_flags;
    };
    expectation = {
      lines = [ "rc-manager=resolvconf" ];
      flags = [ "-Dresolvconf=${resolvconf_program}" ];
    };
  }
  {
    name = "every realization of a resolved networkmanager names the same NetworkManager";
    outcome = unique (map package_path (package_references resolved_outcome));
    expectation = [ resolved_package.drvPath ];
  }
  {
    name =
      "network_manager and modem_manager follow the authorization of their flavor, "
      + "where it has one, without naming its adapter";
    outcome = dependency_table everything;
    expectation = [
      {
        name = "wpa_supplicant";
        keys = [ bus_key ];
        awaited_ports = [ ];
      }
      {
        name = "network_manager";
        keys = [ bus_key ];
        awaited_ports = [ authorization_key ];
      }
      {
        name = "network_manager_dispatcher";
        keys = [ bus_key ];
        awaited_ports = [ ];
      }
      {
        name = "modem_manager";
        keys = [ bus_key ];
        awaited_ports = [ authorization_key ];
      }
    ];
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
    name = "a networkmanager retains the hardware address and hides it while it scans";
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
        scan_randomization = false;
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
        home_network // { key_management = "simultaneous_peer_authentication"; }
      ) ".*key-mgmt=sae\n.*";
      hidden = profile_pattern (
        home_network // { concealment = true; }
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
    name =
      "a profile connects by itself by default and waits for a hand without its automatic"
      + " connection";
    outcome = {
      automatic = profile_pattern home_network ".*autoconnect=true\n.*";
      manual = profile_pattern (
        home_network // { automatic_connection = false; }
      ) ".*autoconnect=false\n.*";
    };
    expectation = {
      automatic = true;
      manual = true;
    };
  }
  {
    name = "a network without a method of IPv6 disables that version";
    outcome = profile_pattern (
      home_network
      // {
        addressing = home_network.addressing // {
          internet_protocol_version_6 = null;
        };
      }
    ) ".*[[]ipv6[]]\nmethod=disabled\n.*";
    expectation = true;
  }
  {
    name =
      "a network whose name is a secret broadcasts the written name, read like its passphrase, "
      + "and a network needs exactly one of its name and its secret name";
    outcome = {
      ssid =
        profile_pattern
          (
            home_network
            // {
              name = null;
              secret_name = fixture.secret;
            }
          )
          ".*wifi_name=\"[$][(]cat \"/run/secrets/network/wifi/home/secret_name\"[)]\".*";
      errors = map (stated_error: stated_error.variant) (
        cymenixos.type.specification_errors {
          type = cymenixos.network.structures.wifi.network;
          value = home_network // {
            secret_name = fixture.secret;
          };
        }
      );
    };
    expectation = {
      ssid = true;
      errors = [ "type_mismatch" ];
    };
  }
  {
    name =
      "a wifi network that yields to the cable gives NetworkManager an executable"
      + " dispatcher program, and without one there is none";
    outcome = {
      yielding = map (file: file.mode) yielding_files;
      concurrent = dispatcher_files { home = home_network; };
    };
    expectation = {
      yielding = [ "0755" ];
      concurrent = [ ];
    };
  }
  {
    name =
      "at the events up and down alone, while an ethernet device is connected, the dispatcher"
      + " program takes every yielding"
      + " network down and prevents it from connecting, and without a cable it restores its"
      + " automatic connection";
    outcome = {
      event = dispatcher_pattern ".*up [|] down[)] ;;\n *[*][)] exit 0 ;;\n.*device_states=.*";
      cable = dispatcher_pattern ".*--line-regexp \"ethernet:connected\".*";
      home = dispatcher_pattern ".*\narrange_profile \"home\" \"yes\"\n.*";
      alt_home = dispatcher_pattern ".*\narrange_profile \"alt_home\" \"no\"\n.*";
      guest = dispatcher_pattern ".*\"guest\".*";
      down = dispatcher_pattern ".*nmcli connection down id \"[$]profile_name\".*";
      modification = dispatcher_pattern (
        ".*nmcli connection modify --temporary id \"[$]profile_name\" [\\]\n"
        + " *\"[$]connection_field\" \"[$]profile_connection\"\n.*"
      );
    };
    expectation = {
      event = true;
      cable = true;
      home = true;
      alt_home = true;
      guest = false;
      down = true;
      modification = true;
    };
  }
  {
    name =
      "the profiles of a networkmanager yield to the cable again after every reload,"
      + " which restores their automatic connection";
    outcome = {
      yielding =
        match ".*nmcli connection reload\n.*cable-precedence.*" yielding_program
        != null;
      concurrent =
        match ".*cable-precedence.*" (profile_program home_network) != null;
    };
    expectation = {
      yielding = true;
      concurrent = false;
    };
  }
]
