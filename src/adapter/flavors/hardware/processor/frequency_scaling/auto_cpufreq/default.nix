{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    auto-cpufreq
    bash
    coreutils
    gnugrep
    kmod
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  daemon = process.invocation "${auto-cpufreq}/bin/auto-cpufreq" [ "--daemon" ];
  tool_packages = [
    bash
    coreutils
    gnugrep
    kmod
  ];
  tool_directory = package: "${package}/bin";
  daemon_path = concatStringsSep ":" (map tool_directory tool_packages);
  service = {
    name = "auto_cpufreq";
    log.name = "auto_cpufreq";
    invocation = daemon // {
      environment.PATH = daemon_path;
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
