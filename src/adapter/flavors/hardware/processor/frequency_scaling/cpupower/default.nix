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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "emulation"
  ];
  required_realizations = [ "root" ];
  settings = structure "cpupower" {
    governor = structure.field governor { };
  };
  implementation =
    { settings, ... }:
    let
      governor_invocation =
        process.invocation (lib.getExe governor_program) [ settings.governor ]
        // {
          necessity = "none";
        };
    in
    {
      interface.realization.emulation = [ { removal = true; } ];
      interface.realization.root = [
        {
          programs = [ cpupower ];
          phases.transition = [ governor_invocation ];
        }
      ];
    };
}
