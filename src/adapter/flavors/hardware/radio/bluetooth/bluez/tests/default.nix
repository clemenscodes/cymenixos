{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    elem
    filter
    hasAttr
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/radio/bluetooth";
  inherit (node.adapters) bluez;
  controller_node =
    controller:
    filling {
      type = node.port.settings;
      value = { inherit controller; };
    };
  outcome =
    controller: value:
    bluez.implementation {
      node = controller_node controller;
      settings = filling {
        type = bluez.settings;
        inherit value;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  received_value =
    controller: value: channel:
    head (outcome controller value).interface.realization.${channel};
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  file_summary = path: {
    package = package_name path;
    file = package_file path;
  };
  device_rules = (plain_value "devices").rules.files;
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    arguments = map argument_text service.invocation.arguments;
  };
  plain_value = received_value { } { };
  services = value: (received_value { } value "services").services;
  configuration_source =
    controller: value:
    let
      root_work = received_value controller value "root";
    in
    (head root_work.configuration_files).source;
  configuration_change =
    controller: value:
    configuration_source { } { } != configuration_source controller value;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = bluez.settings;
        inherit value;
      }
    );
  default_settings = filling {
    type = bluez.settings;
    value = { };
  };
  inherit (cymenixos.packages.lib) unique;
  inherit (plain_value "authorization") realizations;
  message_destination = message: message.destination;
  realization_summary = realization: {
    inherit (realization) resource_name actions;
    group = realization.group or null;
    destinations = unique (map message_destination realization.messages);
  };
  action_messages =
    action:
    let
      action_realization = realization: elem action realization.actions;
    in
    (head (filter action_realization realizations)).messages;
  administration_interfaces = [
    null
    "org.bluez.Adapter1"
    "org.bluez.AgentManager1"
  ];
  administration_message =
    message:
    elem message.interface administration_interfaces
    || message.member == "Pair"
    || message.member == "Set";
in
[
  {
    name =
      "bluez offers its realization in seven channels of the flavor and retains its pairings in the"
      + " channel persistence";
    outcome = attrNames (outcome { } { }).interface.realization;
    expectation = [
      "authorization"
      "bus"
      "devices"
      "drivers"
      "persistence"
      "probes"
      "root"
      "services"
    ];
  }
  {
    name = "bluez retains the kernel as handler of the input devices by default";
    outcome = {
      inherit (default_settings)
        enabled_features
        human_interface_devices
        ;
    };
    expectation = {
      enabled_features = [ ];
      human_interface_devices = "kernel";
    };
  }
  {
    name = "the bluetooth daemon stays in the foreground and reads its file";
    outcome = map service_summary (services { });
    expectation = [
      {
        name = "bluetooth";
        package = "bluez";
        file = "/libexec/bluetooth/bluetoothd";
        arguments = [
          "--nodetach"
          "--configfile"
          "/etc/bluetooth/main.conf"
        ];
      }
    ];
  }
  {
    name = "the bluetooth daemon starts only once the system bus runs";
    outcome = map (port: port.key) (builtins.head (services { })).dependencies;
    expectation = [ "flavors.(flavor).services.message_bus" ];
  }
  {
    name = "bluez knows no manager and gives the authorization no policy";
    outcome = (plain_value "authorization").providers or [ ];
    expectation = [ ];
  }
  {
    name = "the devices receive the rules of bluez and open no device to everyone";
    outcome = map file_summary device_rules;
    expectation = [
      {
        package = "bluez";
        file = "/lib/udev/rules.d/97-hid2hci.rules";
      }
    ];
  }
  {
    name = "the kernel stops the autosuspend of the bluetooth adapters";
    outcome = (plain_value "drivers").parameters;
    expectation = [ "btusb.enable_autosuspend=n" ];
  }
  {
    name = "the root retains the state of bluetooth private to its owner";
    outcome = (plain_value "root").directories;
    expectation = [
      {
        path = "/var/lib/bluetooth";
        mode = "0700";
      }
    ];
  }
  {
    name = "the root installs bluez alone";
    outcome = map package_name (plain_value "root").programs;
    expectation = [ "bluez" ];
  }
  {
    name = "the configuration is a directory at /etc/bluetooth";
    outcome =
      let
        file = head (plain_value "root").configuration_files;
      in
      {
        inherit (file) path;
        source = package_name file.source;
      };
    expectation = {
      path = "/etc/bluetooth";
      source = "bluetooth-configuration";
    };
  }
  {
    name = "every choice of the controller changes the configuration";
    outcome = [
      (configuration_change { mode = "low_energy"; } { })
      (configuration_change { mode = "basic_rate"; } { })
      (configuration_change { fast_connection = true; } { })
      (configuration_change { automatic_power = true; } { })
      (configuration_change { } { enabled_features = [ "Experimental" ]; })
      (configuration_change { } { human_interface_devices = "userspace"; })
    ];
    expectation = [
      true
      true
      true
      true
      true
      true
    ];
  }
  {
    name = "the same choices yield the same configuration";
    outcome =
      configuration_source { mode = "low_energy"; } { }
      == configuration_source { mode = "low_energy"; } { };
    expectation = true;
  }
  {
    name = "a handler of input devices beside the two known ones is refused";
    outcome = setting_variants { human_interface_devices = "firmware"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a manager is no setting of bluez";
    outcome = setting_variants { manager = { }; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a list of features that is a single text is refused";
    outcome = setting_variants { enabled_features = "Experimental"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that bluez does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the messages of bluez realize the use and the administration of bluetooth";
    outcome = map realization_summary realizations;
    expectation = [
      {
        resource_name = "bluetooth";
        actions = [ "use" ];
        group = null;
        destinations = [ "org.bluez" ];
      }
      {
        resource_name = "bluetooth";
        actions = [ "administer" ];
        group = null;
        destinations = [ "org.bluez" ];
      }
    ];
  }
  {
    name = "the use of bluetooth sends no message of its administration";
    outcome = filter administration_message (action_messages "use");
    expectation = [ ];
  }
  {
    name = "the administration of bluetooth reaches every message of bluez";
    outcome = action_messages "administer";
    expectation = [
      {
        destination = "org.bluez";
        interface = null;
        member = null;
      }
    ];
  }
  {
    name = "the use of bluetooth connects the devices of its account";
    outcome = filter (message: message.interface == "org.bluez.Device1") (
      action_messages "use"
    );
    expectation = [
      {
        destination = "org.bluez";
        interface = "org.bluez.Device1";
        member = "Connect";
      }
      {
        destination = "org.bluez";
        interface = "org.bluez.Device1";
        member = "Disconnect";
      }
      {
        destination = "org.bluez";
        interface = "org.bluez.Device1";
        member = "ConnectProfile";
      }
      {
        destination = "org.bluez";
        interface = "org.bluez.Device1";
        member = "DisconnectProfile";
      }
    ];
  }
  {
    name = "the machine needs no group of bluetooth";
    outcome = hasAttr "groups" (plain_value "root");
    expectation = false;
  }
  {
    name = "the bus reads the policy of bluez that admits root alone";
    outcome = map package_name (plain_value "bus").providers;
    expectation = [ "bluez-bus-policy" ];
  }
]
