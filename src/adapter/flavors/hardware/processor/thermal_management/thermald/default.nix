{ cymenixos, ... }:
let
  inherit (cymenixos.packages) thermald;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  service = {
    name = "thermald";
    log.name = "thermald";
    invocation = process.invocation "${thermald}/sbin/thermald" [
      "--no-daemon"
      "--dbus-enable"
    ];
    dependencies = [ ports.flavors.services.message_bus ];
  };
in
adapter {
  port = ports.flavors.hardware.processor.thermal_management;
  name = "thermald";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.init { services = [ service ]; })
      (contribution ports.flavors.services.message_bus {
        providers = [ thermald ];
      })
      (contribution ports.flavors.base.hierarchy { programs = [ thermald ]; })
    ];
  };
}
