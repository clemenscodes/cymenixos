{ platform, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    elemAt
    genList
    parseDrvName
    ;
  node_path = "flavors/network/connection";
  networkmanager = platform.tree.nodes.${node_path}.adapters.networkmanager;
  home_network = {
    name = "home";
    passphrase_file = "/run/secrets/home";
    priority = 0;
    addressing = {
      internet_protocol_version_4 = "automatic";
      internet_protocol_version_6 = "automatic";
    };
  };
  implementation =
    {
      managed_device_kinds,
      networks,
    }:
    networkmanager.implementation {
      node = {
        inherit managed_device_kinds;
        wifi = {
          inherit networks;
          secret_file = null;
        };
      };
      settings = { };
      dependencies.name_resolution = null;
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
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
  without_modem = implementation {
    managed_device_kinds = [ "ethernet" ];
    networks = { };
  };
  with_network = implementation {
    managed_device_kinds = [ "wifi" ];
    networks.home = home_network;
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  contribution_of =
    outcome: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence outcome.contributions)).value;
  services = outcome: (contribution_of outcome "flavors.startup.init").services;
  service_name = service: service.name;
  hierarchy = outcome: contribution_of outcome "flavors.base.hierarchy";
  authorization =
    outcome: contribution_of outcome "flavors.security.authorization";
  provider_name = provider: (parseDrvName provider.name).name;
  step_name = step: step.name;
  step_names = outcome: map step_name (hierarchy outcome).steps.transition;
  argument_text = argument: argument.text;
  steps_of = outcome: (hierarchy outcome).steps.transition;
  state_step = outcome: head (steps_of outcome);
  file_path = file: file.path;
  supplicant = head (services everything);
  supplicant_arguments = map argument_text supplicant.invocation.arguments;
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
    name = "a networkmanager hands its state to the persistence of the machine";
    outcome = (contribution_of everything "system.storage.persistence").directories;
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
    name = "a networkmanager trusts no group beside the grants";
    outcome = map provider_name (authorization everything).providers;
    expectation = [
      "networkmanager"
      "modemmanager"
    ];
  }
]
