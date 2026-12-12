{ cymenixos, ... }:
let
  inherit (builtins)
    derivation
    elem
    filter
    hasAttr
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/radio/bluetooth";
  inherit (node.adapters) bluez;
  manager = derivation {
    name = "manager-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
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
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_match = key: contribution: contribution.receiver.key == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    controller: value: key:
    let
      inherit (outcome controller value) contributions;
      matches = filter (receiver_match (port_key key)) contributions;
    in
    (head matches).value;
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
  device_rules = (plain_value "hardware.devices").rules.files;
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    arguments = map argument_text service.invocation.arguments;
  };
  authorization = managed_value "security.authorization";
  bus = managed_value "services.message_bus";
  plain_value = received_value { } { };
  managed_value = received_value { } managed_settings;
  services = value: (received_value { } value "startup.init").services;
  configuration_source =
    controller: value:
    let
      hierarchy = received_value controller value "base.hierarchy";
    in
    (head hierarchy.configuration_files).source;
  configuration_change =
    controller: value:
    configuration_source { } { } != configuration_source controller value;
  managed_settings = {
    inherit manager;
  };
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
  inherit (plain_value "security.authorization") realizations;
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
      "bluez contributes to six ports of the flavor and keeps its pairings in the persistence of"
      + " the system";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { } { }).contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).base.hierarchy"
      "system.storage.persistence"
    ];
  }
  {
    name = "bluez keeps the kernel as handler of the input devices by default";
    outcome = {
      inherit (default_settings)
        enabled_features
        human_interface_devices
        manager
        ;
    };
    expectation = {
      enabled_features = [ ];
      human_interface_devices = "kernel";
      manager = null;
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
    name = "a manager adds its mechanism as a second service";
    outcome = map service_summary (services managed_settings);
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
      {
        name = "bluetooth_manager";
        package = "manager";
        file = "/libexec/blueman-mechanism";
        arguments = [ "--stop-timer" ];
      }
    ];
  }
  {
    name = "without a manager the authorization receives no policy";
    outcome = (plain_value "security.authorization").providers;
    expectation = [ ];
  }
  {
    name = "a manager is a policy of the authorization and of the message bus";
    outcome = {
      authorization = map package_name authorization.providers;
      message_bus = map package_name bus.providers;
    };
    expectation = {
      authorization = [ "manager" ];
      message_bus = [
        "bluez-bus-policy"
        "manager"
      ];
    };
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
    outcome = (plain_value "startup.kernel").parameters;
    expectation = [ "btusb.enable_autosuspend=n" ];
  }
  {
    name = "the hierarchy keeps the state of bluetooth private to its owner";
    outcome = (plain_value "base.hierarchy").directories;
    expectation = [
      {
        path = "/var/lib/bluetooth";
        mode = "0700";
      }
    ];
  }
  {
    name = "the hierarchy installs bluez and its manager";
    outcome = {
      plain = map package_name (plain_value "base.hierarchy").programs;
      managed = map package_name (managed_value "base.hierarchy").programs;
    };
    expectation = {
      plain = [ "bluez" ];
      managed = [
        "bluez"
        "manager"
      ];
    };
  }
  {
    name = "the configuration is a directory at /etc/bluetooth";
    outcome =
      let
        file = head (plain_value "base.hierarchy").configuration_files;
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
      (configuration_change { connection = "fast_connection"; } { })
      (configuration_change { power = "automation"; } { })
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
    name = "a manager that is a text is refused";
    outcome = setting_variants { manager = "blueman"; };
    expectation = [ "type_mismatch" ];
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
    outcome = hasAttr "groups" (plain_value "base.hierarchy");
    expectation = false;
  }
  {
    name = "the bus reads the policy of bluez that admits root alone";
    outcome = map package_name (plain_value "services.message_bus").providers;
    expectation = [ "bluez-bus-policy" ];
  }
]
