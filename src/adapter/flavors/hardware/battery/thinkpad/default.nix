{ cymenixos, ... }:
let
  inherit (builtins) readFile toString;
  inherit (cymenixos.packages)
    coreutils
    kmod
    lib
    writeShellApplication
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  charge_program = writeShellApplication {
    name = "battery-charge";
    runtimeInputs = [
      coreutils
      kmod
    ];
    text = readFile ./charge.sh;
  };
  recognition = type.enumeration [
    "firmware"
    "assertion"
  ];
  charge_retry = {
    interval.milliseconds = 500;
    time_bound.milliseconds = 10000;
  };
in
adapter {
  port = ports.flavors.hardware.battery;
  name = "thinkpad";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "thinkpad" {
    recognition = structure.field recognition { default = "firmware"; };
  };
  implementation =
    { node, settings, ... }:
    let
      charge_invocation = process.invocation (lib.getExe charge_program) [
        settings.recognition
        (toString node.charge.start)
        (toString node.charge.stop)
      ];
      charge_step = process.step "battery_charge" charge_invocation {
        predecessors = [ "activation" ];
        retry = charge_retry;
      };
    in
    {
      interface = { inherit (node) device; };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          steps.transition = [ charge_step ];
        })
      ];
    };
}
