{ cymenixos, ... }:
let
  inherit (builtins) elemAt match;
  shutdown = import ../. {
    busybox = "/busybox";
    coreutils = "/coreutils";
    kexec-tools = "/kexec-tools";
    inherit (cymenixos) process;
    termination_delay = "2";
    util-linux = "/util-linux";
  };
  argument_text = argument: argument.text;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map argument_text invocation.arguments;
    environment = invocation.environment or { };
  };
  shell_record =
    invocation:
    let
      record = invocation_record invocation;
    in
    record
    // {
      arguments = [ (elemAt record.arguments 0) ];
    };
  shell_program = "/busybox/bin/busybox";
  any_record =
    invocation:
    if invocation.program == shell_program then
      shell_record invocation
    else
      invocation_record invocation;
in
[
  {
    name =
      "stage 3 ends every remaining process, releases the swap, syncs the disks, "
      + "then releases every file system but the overlays and the file systems of the kernel,"
      + " and starts a loaded kernel last";
    outcome = map any_record shutdown;
    expectation = [
      {
        program = "/busybox/bin/busybox";
        arguments = [ "sh" ];
        environment = { };
      }
      {
        program = "/util-linux/bin/swapoff";
        arguments = [ "--all" ];
        environment = { };
      }
      {
        program = "/coreutils/bin/sync";
        arguments = [ ];
        environment = { };
      }
      {
        program = "/util-linux/bin/umount";
        arguments = [
          "--all"
          "--read-only"
          "--types"
          "nooverlay,proc,sysfs,devtmpfs,devpts"
        ];
        environment = { };
      }
      {
        program = "/busybox/bin/busybox";
        arguments = [ "sh" ];
        environment = { };
      }
      {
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
        termination = elemAt shutdown 0;
        inherit (elemAt termination.arguments 2) text;
      in
      match ".*killall5 -15\n[^\n]*sleep 2\n[^\n]*killall5 -9\n.*" text;
    expectation = [ ];
  }
  {
    name =
      "the release retains /proc, so the protection of the root reads /proc/mounts after it and"
      + " remounts the root read only";
    outcome = {
      proc_retained =
        match ".*,proc,.*" (elemAt (elemAt shutdown 3).arguments 3).text != null;
      protection_reading =
        match ".*findmnt .*--mountpoint /[)].*" (elemAt (elemAt shutdown 4).arguments 2)
        .text != null;
    };
    expectation = {
      proc_retained = true;
      protection_reading = true;
    };
  }
  {
    name = "the root is protected before the start of a loaded kernel, which comes last";
    outcome = {
      protection =
        match ".*mount --options remount,ro /\n.*" (elemAt (elemAt shutdown 4).arguments 2)
        .text != null;
      kexec =
        match ".*kexec --exec\n.*" (elemAt (elemAt shutdown 5).arguments 2).text
        != null;
    };
    expectation = {
      protection = true;
      kexec = true;
    };
  }
]
