{ cymenixos, ... }:
let
  inherit (builtins) readFile;
  inherit (cymenixos.packages.linuxPackages) cpupower;
  inherit (cymenixos.packages) lib writeShellApplication;
  governor_program = writeShellApplication {
    name = "processor-governor";
    runtimeInputs = [ cpupower ];
    text = readFile ./governor.sh;
  };
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  governor = type.enumeration [
    "performance"
    "powersave"
    "schedutil"
    "ondemand"
    "conservative"
  ];
in
adapter {
  port = ports.flavors.hardware.processor.frequency_scaling;
  name = "cpupower";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "cpupower" {
    governor = structure.field governor { };
  };
  implementation =
    { settings, ... }:
    let
      governor_invocation = process.invocation (lib.getExe governor_program) [
        settings.governor
      ];
      governor_step = process.step "processor_governor" governor_invocation {
        predecessors = [ "activation" ];
      };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ cpupower ];
          steps.transition = [ governor_step ];
        })
      ];
    };
}
