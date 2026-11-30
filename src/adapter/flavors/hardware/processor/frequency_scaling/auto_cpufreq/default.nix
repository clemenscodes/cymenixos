{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) auto-cpufreq bash coreutils;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  daemon = process.invocation "${auto-cpufreq}/bin/auto-cpufreq" [ "--daemon" ];
  service = {
    name = "auto_cpufreq";
    log.name = "auto_cpufreq";
    invocation = daemon // {
      environment.PATH = "${bash}/bin:${coreutils}/bin";
    };
  };
in
adapter {
  port = ports.flavors.hardware.processor.frequency_scaling;
  name = "auto_cpufreq";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.init { services = [ service ]; })
      (contribution ports.flavors.base.hierarchy {
        programs = [ auto-cpufreq ];
      })
    ];
  };
}
