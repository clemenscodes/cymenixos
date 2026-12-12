{ cymenixos, ... }:
let
  inherit (builtins) elem elemAt match;
  shutdown = import ../. {
    busybox = "/busybox";
    coreutils = "/coreutils";
    kexec-tools = "/kexec-tools";
    inherit (cymenixos) process;
    termination_delay = "2";
    util-linux = "/util-linux";
  };
  argument_text = argument: argument.text;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map argument_text step.invocation.arguments;
    environment = step.invocation.environment or { };
  };
  shell_record =
    step:
    let
      record = step_record step;
    in
    record
    // {
      arguments = [ (elemAt record.arguments 0) ];
    };
  shell_names = [
    "process_termination"
    "root_protection"
    "kexec_start"
  ];
  any_record =
    step:
    if elem step.name shell_names then shell_record step else step_record step;
in
[
  {
    name =
      "stage 3 ends every remaining process, releases the swap, syncs the disks, "
      + "then releases every file system but the overlays, and starts a loaded kernel last";
    outcome = map any_record shutdown.steps;
    expectation = [
      {
        name = "process_termination";
        predecessors = [ ];
        program = "/busybox/bin/busybox";
        arguments = [ "sh" ];
        environment = { };
      }
      {
        name = "swap_release";
        predecessors = [ "process_termination" ];
        program = "/util-linux/bin/swapoff";
        arguments = [ "--all" ];
        environment = { };
      }
      {
        name = "disk_synchronization";
        predecessors = [ "swap_release" ];
        program = "/coreutils/bin/sync";
        arguments = [ ];
        environment = { };
      }
      {
        name = "file_system_release";
        predecessors = [ "disk_synchronization" ];
        program = "/util-linux/bin/umount";
        arguments = [
          "--all"
          "--read-only"
          "--types"
          "nooverlay"
        ];
        environment = { };
      }
      {
        name = "root_protection";
        predecessors = [ "file_system_release" ];
        program = "/busybox/bin/busybox";
        arguments = [ "sh" ];
        environment = { };
      }
      {
        name = "kexec_start";
        predecessors = [ "root_protection" ];
        program = "/busybox/bin/busybox";
        arguments = [ "sh" ];
        environment = { };
      }
    ];
  }
  {
    name = "the termination waits the delay it receives between the signals TERM and KILL";
    outcome =
      let
        termination = elemAt shutdown.steps 0;
        inherit (elemAt termination.invocation.arguments 2) text;
      in
      match ".*killall5 -15\n[^\n]*sleep 2\n[^\n]*killall5 -9\n.*" text;
    expectation = [ ];
  }
]
