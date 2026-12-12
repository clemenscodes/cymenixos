{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    lib
    linkFarm
    writeText
    ;
  inherit (lib)
    boolToString
    concatLines
    optional
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field;
  bus_policy = linkFarm "bluez-bus-policy" [
    {
      name = "share/dbus-1/system.d/bluetooth.conf";
      path = ./foreign_code/bluetooth.conf;
    }
  ];
  bluez_message = interface: member: {
    destination = "org.bluez";
    inherit interface member;
  };
  interface_message = interface: bluez_message interface null;
  property_message = bluez_message "org.freedesktop.DBus.Properties";
  device_message = bluez_message "org.bluez.Device1";
  use_interfaces = [
    "org.freedesktop.DBus.ObjectManager"
    "org.freedesktop.DBus.Introspectable"
    "org.bluez.Media1"
    "org.bluez.MediaTransport1"
    "org.bluez.MediaControl1"
    "org.bluez.MediaPlayer1"
    "org.bluez.MediaFolder1"
    "org.bluez.MediaItem1"
    "org.bluez.ProfileManager1"
    "org.bluez.BatteryProviderManager1"
    "org.bluez.GattCharacteristic1"
    "org.bluez.GattDescriptor1"
  ];
  use_members = {
    property = [
      "Get"
      "GetAll"
    ];
    device = [
      "Connect"
      "Disconnect"
      "ConnectProfile"
      "DisconnectProfile"
    ];
  };
  use_messages =
    map interface_message use_interfaces
    ++ map property_message use_members.property
    ++ map device_message use_members.device;
  administration_messages = [ (bluez_message null null) ];
  resource_name = cymenixos.permission.resources.bluetooth.name;
  use_realization = {
    inherit resource_name;
    actions = [ "use" ];
    messages = use_messages;
  };
  administration_realization = {
    inherit resource_name;
    actions = [ "administer" ];
    messages = administration_messages;
  };
  controller_modes = {
    dual_mode = "dual";
    basic_rate = "bredr";
    low_energy = "le";
  };
  device_handlers = type.enumeration [
    "kernel"
    "userspace"
  ];
  manager_service = manager: {
    name = "bluetooth_manager";
    log.name = "bluetooth_manager";
    invocation = process.invocation "${manager}/libexec/blueman-mechanism" [
      "--stop-timer"
    ];
  };
in
adapter {
  port = ports.flavors.hardware.radio.bluetooth;
  name = "bluez";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.hardware.devices
    ports.flavors.security.authorization
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
    ports.system.storage.persistence
  ];
  settings = structure "bluez" {
    package = field type.derivation { default = cymenixos.packages.bluez; };
    manager = field (type.option type.derivation) { default = null; };
    enabled_features = list_field type.text;
    human_interface_devices = field device_handlers { default = "kernel"; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) controller;
      inherit (settings) enabled_features human_interface_devices;
      fast_presence = controller.connection == "fast_connection";
      fast_connection = boolToString fast_presence;
      automatic_power = boolToString (controller.power == "automation");
      controller_mode = controller_modes.${controller.mode};
      bluez = settings.package;
      managers = optional (settings.manager != null) settings.manager;
      features = concatStringsSep "," enabled_features;
      feature_presence = enabled_features != [ ];
      features_lines = optional feature_presence "Enable=${features}";
      main_lines = [
        "[General]"
        "ControllerMode=${controller_mode}"
      ]
      ++ features_lines
      ++ [
        "FastConnectable=${fast_connection}"
        ""
        "[Policy]"
        "AutoEnable=${automatic_power}"
      ];
      main_configuration = writeText "main.conf" (concatLines main_lines);
      userspace_devices = boolToString (human_interface_devices == "userspace");
      input_configuration = writeText "input.conf" ''
        [General]
        UserspaceHID=${userspace_devices}
      '';
      configuration_directory = linkFarm "bluetooth-configuration" [
        {
          name = "main.conf";
          path = main_configuration;
        }
        {
          name = "input.conf";
          path = input_configuration;
        }
      ];
      daemon = "${bluez}/libexec/bluetooth/bluetoothd";
      daemon_service = {
        name = "bluetooth";
        log.name = "bluetooth";
        invocation = process.invocation daemon [
          "--nodetach"
          "--configfile"
          "/etc/bluetooth/main.conf"
        ];
        dependencies = [ ports.flavors.services.message_bus ];
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ daemon_service ] ++ map manager_service managers;
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ bus_policy ] ++ managers;
        })
        (contribution ports.flavors.security.authorization {
          providers = managers;
          realizations = [
            use_realization
            administration_realization
          ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = [ "${bluez}/lib/udev/rules.d/97-hid2hci.rules" ];
        })
        (contribution ports.flavors.startup.kernel {
          parameters = [ "btusb.enable_autosuspend=n" ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ bluez ] ++ managers;
          configuration_files = [
            {
              path = "/etc/bluetooth";
              source = "${configuration_directory}";
            }
          ];
          directories = [
            {
              path = "/var/lib/bluetooth";
              mode = "0700";
            }
          ];
        })
        (contribution ports.system.storage.persistence {
          directories = [
            {
              path = "/var/lib/bluetooth";
              mode = "0700";
            }
          ];
        })
      ];
    };
}
