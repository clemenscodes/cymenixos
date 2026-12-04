{
  lib,
  machine_run,
  platform,
  util-linux,
  writeShellScript,
}:
let
  console = lib.recursiveUpdate machine_run.console_flavor {
    base.userland.adapter = "busybox";
  };
  machine = platform.machine {
    inherit (machine_run) system;
    flavors = {
      default_flavor = "console";
      inherit console;
    };
  };
  root_damage = writeShellScript "root-damage" ''
    for disk_file in "$@"; do
      start=$(${util-linux}/bin/partx --show --noheadings --output START --nr 1 "$disk_file")
      dd if=/dev/zero of="$disk_file" bs=512 seek="$start" count=2048 conv=notrunc status=none
    done
  '';
in
machine_run.gate {
  name = "rescue_shell";
  inherit machine;
  report_tag = "rescue_shell";
  boot_source = "kernel";
  disk_preparation = root_damage;
  rescue_expectation = true;
  console_inputs = [
    {
      prompt = "error: cymenixos plan: step";
      text = "exit";
    }
    {
      prompt = "rescue: the shell ended";
      text = "ls /sys > /dev/null && echo rescue-$((20 + 22))";
    }
  ];
  success_report = "rescue-42";
}
