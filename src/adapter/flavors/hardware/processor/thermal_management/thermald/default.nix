{ cymenixos, ... }:
let
  inherit (cymenixos.packages) thermald;
  inherit (cymenixos)
    adapter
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "root"
    "emulation"
  ];
  required_realizations = [
    "bus"
    "root"
  ];
  implementation = _: {
    interface.realization = {
      services = [ { services = [ service ]; } ];
      bus = [ { providers = [ thermald ]; } ];
      root = [ { programs = [ thermald ]; } ];
      emulation = [ { removal = true; } ];
    };
  };
}
