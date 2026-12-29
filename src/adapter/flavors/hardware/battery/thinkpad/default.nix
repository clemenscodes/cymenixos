{ cymenixos, ... }:
let
  inherit (builtins) readFile toString;
  inherit (cymenixos.packages)
    coreutils
    lib
    writeShellApplication
    ;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  charge_program = writeShellApplication {
    name = "battery-charge";
    runtimeInputs = [ coreutils ];
    text = readFile ./charge.sh;
  };
  recognition = type.enumeration [
    "firmware"
    "assertion"
  ];
  module_name = "thinkpad_acpi";
  assertion_option = "options ${module_name} force_load=1";
  first_battery = "BAT0";
  system_files = "/sys";
  charge_retry = {
    interval.milliseconds = 500;
    time_bound.milliseconds = 10000;
  };
in
adapter {
  port = ports.flavors.hardware.battery;
  name = "thinkpad";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "drivers"
    "root"
    "emulation"
  ];
  required_realizations = [ "root" ];
  settings = structure "thinkpad" {
    recognition = structure.field recognition { default = "firmware"; };
  };
  implementation =
    { node, settings, ... }:
    let
      charge_invocation = process.invocation (lib.getExe charge_program) [
        (toString node.charge.start)
        (toString node.charge.stop)
        system_files
      ];
      charge_retry_invocation = charge_invocation // {
        retry = charge_retry;
        necessity = "none";
      };
      assertion_presence = settings.recognition == "assertion";
      module_options = optional assertion_presence assertion_option;
    in
    {
      interface = {
        device = if node.device == null then first_battery else node.device;
        realization = {
          emulation = [ { removal = true; } ];
          drivers = [
            {
              modules = {
                start = [ module_name ];
                configuration = module_options;
              };
            }
          ];
          root = [ { phases.transition = [ charge_retry_invocation ]; } ];
        };
      };
    };
}
