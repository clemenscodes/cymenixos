{ cymenixos, ... }:
let
  inherit (cymenixos.packages) udisks2;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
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
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.hardware.devices
    ports.flavors.security.authorization
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.init { services = [ service ]; })
      (contribution ports.flavors.services.message_bus {
        providers = [ udisks2 ];
      })
      (contribution ports.flavors.hardware.devices {
        rules.files = [ "${udisks2}/lib/udev/rules.d/80-udisks2.rules" ];
      })
      (contribution ports.flavors.security.authorization {
        providers = [ udisks2 ];
      })
      (contribution ports.flavors.base.hierarchy {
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
      })
    ];
  };
}
