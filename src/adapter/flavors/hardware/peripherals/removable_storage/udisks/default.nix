{ cymenixos, ... }:
let
  inherit (cymenixos.packages) udisks2;
  inherit (cymenixos)
    adapter
    ports
    process
    ;
  storage_action = name: "org.freedesktop.udisks2.${name}";
  storage_realization = action_name: identities: {
    resource_name = "removable_storage";
    actions = [ action_name ];
    action_identities = map storage_action identities;
  };
  storage_realizations = [
    (storage_realization "mount" [
      "filesystem-mount"
      "encrypted-unlock"
    ])
    (storage_realization "unmount" [
      "filesystem-unmount-others"
      "eject-media"
    ])
    (storage_realization "format" [ "modify-device" ])
  ];
  service = {
    name = "udisks";
    log.name = "udisks";
    invocation = process.invocation "${udisks2}/libexec/udisks2/udisksd" [ ];
    dependencies = [ ports.flavors.services.message_bus ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.removable_storage;
  name = "udisks";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "devices"
    "authorization"
    "root"
  ];
  required_realizations = [
    "bus"
    "authorization"
    "root"
  ];
  implementation = _: {
    interface.realization = {
      services = [ { services = [ service ]; } ];
      bus = [ { providers = [ udisks2 ]; } ];
      devices = [
        { rules.files = [ "${udisks2}/lib/udev/rules.d/80-udisks2.rules" ]; }
      ];
      authorization = [
        {
          providers = [ udisks2 ];
          realizations = storage_realizations;
        }
      ];
      root = [
        {
          programs = [ udisks2 ];
          directories = [
            { path = "/var/lib/udisks2"; }
            { path = "/run/udisks2"; }
          ];
          configuration_files = [
            {
              path = "/etc/udisks2/udisks2.conf";
              source = "${udisks2}/etc/udisks2/udisks2.conf";
            }
          ];
        }
      ];
    };
  };
}
