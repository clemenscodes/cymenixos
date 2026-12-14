{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    auto-cpufreq
    bash
    coreutils
    gnugrep
    kmod
    lib
    writeText
    ;
  inherit (lib) concatLines optional optionals;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (structure) field option_field;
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
  turbo_value = boost: if boost then "always" else "never";
  power_source = structure "auto_cpufreq power source" {
    governor = option_field type.text;
    turbo = option_field type.boolean;
  };
  power_sources = structure "auto_cpufreq power sources" {
    charger = field power_source { default = { }; };
    battery = field power_source { default = { }; };
  };
  section_lines =
    name: source:
    let
      governor_lines = optional (
        source.governor != null
      ) "governor = ${source.governor}";
      turbo_lines = optional (
        source.turbo != null
      ) "turbo = ${turbo_value source.turbo}";
      lines = governor_lines ++ turbo_lines;
    in
    optionals (lines != [ ]) ([ "[${name}]" ] ++ lines);
  configuration_lines =
    sources:
    section_lines "charger" sources.charger
    ++ section_lines "battery" sources.battery;
  configuration_file = lines: {
    path = "/etc/auto-cpufreq.conf";
    source = "${writeText "auto-cpufreq.conf" (concatLines lines)}";
  };
  process_probe = cymenixos.linux.probe {
    name = "auto_cpufreq";
    expectation = "auto-cpufreq running";
    text = "pgrep --quiet --full auto-cpufreq";
  };
in
adapter {
  port = ports.flavors.hardware.processor.frequency_scaling;
  name = "auto_cpufreq";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "auto_cpufreq" {
    power_sources = field power_sources { default = { }; };
  };
  implementation =
    { settings, ... }:
    let
      lines = configuration_lines settings.power_sources;
      configuration_files = optional (lines != [ ]) (configuration_file lines);
    in
    {
      interface.realization = {
        probes = [ { probes = [ process_probe ]; } ];
        services = [ { services = [ service ]; } ];
        root = [
          {
            programs = [ auto-cpufreq ];
            inherit configuration_files;
          }
        ];
      };
    };
}
