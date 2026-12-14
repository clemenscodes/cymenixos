{ cymenixos }:
let
  inherit (builtins) baseNameOf;
  probe = cymenixos.linux.probe {
    name = "host_name";
    expectation = "host name laptop";
    text = "test \"$(cat /proc/sys/kernel/hostname)\" = laptop";
  };
in
[
  {
    name = "a probe runs its program without arguments and repeats until it passes by default";
    outcome = {
      inherit (probe)
        name
        expectation
        readiness
        repetition
        ;
      program = baseNameOf probe.invocation.program;
      inherit (probe.invocation) arguments;
    };
    expectation = {
      name = "host_name";
      expectation = "host name laptop";
      readiness = false;
      repetition = true;
      program = "host-name-probe";
      arguments = [ ];
    };
  }
]
