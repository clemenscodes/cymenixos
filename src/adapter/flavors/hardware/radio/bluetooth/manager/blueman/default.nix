{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
in
adapter {
  port = ports.flavors.hardware.radio.bluetooth.manager;
  name = "blueman";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "authorization"
    "root"
  ];
  required_realizations = [
    "bus"
    "authorization"
    "root"
  ];
  settings = structure "blueman" {
    package = field type.derivation { default = cymenixos.packages.blueman; };
  };
  implementation =
    { settings, ... }:
    let
      blueman = settings.package;
      mechanism = "${blueman}/libexec/blueman-mechanism";
      mechanism_service = {
        name = "bluetooth_manager";
        log.name = "bluetooth_manager";
        invocation = process.invocation mechanism [ "--stop-timer" ];
      };
    in
    {
      interface.realization = {
        services = [ { services = [ mechanism_service ]; } ];
        bus = [ { providers = [ blueman ]; } ];
        authorization = [ { providers = [ blueman ]; } ];
        root = [ { programs = [ blueman ]; } ];
      };
    };
}
