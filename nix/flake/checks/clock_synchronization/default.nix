{
  callPackage,
  emulation,
  packages,
  platform,
}:
let
  inherit (packages)
    coreutils
    iproute2
    iputils
    kmod
    lib
    python3
    runit
    util-linux
    wireguard-tools
    writeShellApplication
    ;
  inherit (builtins) readFile;
  inherit (lib) getExe recursiveUpdate;
  clock_record =
    callPackage
      ../../../../src/adapter/flavors/network/time/synchronization/chrony/clock_record
      { };
  start_record = writeShellApplication {
    name = "start-record";
    runtimeInputs = [ coreutils ];
    text = ''
      directory="$1${clock_record.directory}"
      mkdir --parents "$directory"
      date --date "2031-01-01 00:00:00 UTC" +%s > "$directory/time"
    '';
  };
  guest = writeShellApplication {
    name = "guest";
    runtimeInputs = [
      clock_record.restoration
      coreutils
      iproute2
      iputils
      kmod
      python3
      runit
      util-linux
      wireguard-tools
    ];
    runtimeEnv = {
      SVDIR = "/run/runit/service";
      RECORD_DIRECTORY = clock_record.directory;
      TIME_SERVER = ./time_server.py;
    };
    text = readFile ./guest.sh;
  };
  flavor = recursiveUpdate emulation.console_flavor {
    network.time.synchronization = {
      adapter = "chrony";
      servers = [
        {
          name = "10.9.0.1";
          kind = "server";
        }
      ];
    };
    services.programs.guest = {
      adapter = "shell";
      output = "console";
      invocations = [ { program = getExe guest; } ];
      handoff = emulation.power_off_invocation;
    };
  };
in
emulation.gate {
  name = "clock_synchronization";
  machine = platform.machine {
    inherit (emulation) system;
    flavors = {
      default_flavor = "clock";
      clock = flavor;
    };
  };
  root_preparation = getExe start_record;
  boot_source = "kernel";
  report_tag = "clock";
  probe_bound_seconds = 900;
  boot_report = "cymenixos: activated flavor clock";
  error_reports = [ "error: clock: " ];
  success_report = "guest: the clock corrects itself";
}
