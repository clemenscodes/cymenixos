{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    elemAt
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/removable_storage";
  inherit (node.adapters) udisks;
  settings = filling {
    type = udisks.settings;
    value = { };
  };
  outcome = udisks.implementation {
    node = { };
    inherit settings;
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  inherit (outcome.interface) realization;
  received_value = channel: head realization.${channel};
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  package_file = path: elemAt (store_parts path) 1;
  service = head (received_value "services").services;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = udisks.settings;
        inherit value;
      }
    );
in
[
  {
    name = "udisks offers its realization in five channels of the interface linux";
    outcome = attrNames realization;
    expectation = [
      "authorization"
      "bus"
      "devices"
      "root"
      "services"
    ];
  }
  {
    name = "udisks runs its daemon without an argument as the service udisks";
    outcome = {
      inherit (service) name;
      inherit (service.invocation) arguments;
      package = package_name service.invocation.program;
      file = package_file service.invocation.program;
    };
    expectation = {
      name = "udisks";
      arguments = [ ];
      package = "udisks";
      file = "/libexec/udisks2/udisksd";
    };
  }
  {
    name = "udisks starts only once the system bus runs";
    outcome = map (port: port.key) service.dependencies;
    expectation = [ "flavors.(flavor).services.message_bus" ];
  }
  {
    name = "the devices receive the rule file of udisks";
    outcome = map package_file (received_value "devices").rules.files;
    expectation = [ "/lib/udev/rules.d/80-udisks2.rules" ];
  }
  {
    name = "the bus and the authorization receive the policies of udisks";
    outcome = map (map package_name) [
      (received_value "bus").providers
      (received_value "authorization").providers
    ];
    expectation = [
      [ "udisks" ]
      [ "udisks" ]
    ];
  }
  {
    name = "udisks realizes the mount, the unmount and the format of removable storage";
    outcome = (received_value "authorization").realizations;
    expectation = [
      {
        resource_name = "removable_storage";
        actions = [ "mount" ];
        action_identities = [
          "org.freedesktop.udisks2.filesystem-mount"
          "org.freedesktop.udisks2.encrypted-unlock"
        ];
      }
      {
        resource_name = "removable_storage";
        actions = [ "unmount" ];
        action_identities = [
          "org.freedesktop.udisks2.filesystem-unmount-others"
          "org.freedesktop.udisks2.eject-media"
        ];
      }
      {
        resource_name = "removable_storage";
        actions = [ "format" ];
        action_identities = [ "org.freedesktop.udisks2.modify-device" ];
      }
    ];
  }
  {
    name = "the root installs udisks and retains its two directories";
    outcome = {
      programs = map package_name (received_value "root").programs;
      inherit (received_value "root") directories;
    };
    expectation = {
      programs = [ "udisks" ];
      directories = [
        { path = "/var/lib/udisks2"; }
        { path = "/run/udisks2"; }
      ];
    };
  }
  {
    name = "a setting of udisks is refused because it declares none";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "udisks reads the configuration its package states";
    outcome = map (file: file.path) (received_value "root").configuration_files;
    expectation = [ "/etc/udisks2/udisks2.conf" ];
  }
]
