{ cymenixos, ... }:
let
  inherit (cymenixos.packages.linuxPackages) cpupower;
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
      governor_invocation = process.invocation "${cpupower}/bin/cpupower" [
        "frequency-set"
        "--governor"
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
