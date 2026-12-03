{ cymenixos, ... }:
let
  shutdown = import ../. {
    coreutils = "/coreutils";
    inherit (cymenixos) process;
    util-linux = "/util-linux";
  };
  argument_text = argument: argument.text;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map argument_text step.invocation.arguments;
  };
in
[
  {
    name = "stage 3 releases the swap, syncs the disks, then releases the file systems";
    outcome = map step_record shutdown.steps;
    expectation = [
      {
        name = "swap_release";
        predecessors = [ ];
        program = "/util-linux/bin/swapoff";
        arguments = [ "--all" ];
      }
      {
        name = "disk_synchronization";
        predecessors = [ "swap_release" ];
        program = "/coreutils/bin/sync";
        arguments = [ ];
      }
      {
        name = "file_system_release";
        predecessors = [ "disk_synchronization" ];
        program = "/util-linux/bin/umount";
        arguments = [
          "--all"
          "--read-only"
        ];
      }
      {
        name = "root_protection";
        predecessors = [ "file_system_release" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--options"
          "remount,ro"
          "/"
        ];
      }
    ];
  }
]
