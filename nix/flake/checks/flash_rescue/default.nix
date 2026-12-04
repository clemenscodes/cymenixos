{
  callPackage,
  lib,
  machine_run,
  openssh,
  platform,
}:
let
  forwarded_port = "2222";
  inherit (callPackage ./flash_machine { inherit machine_run platform; })
    machine
    flash_image
    ;
  session = key: remote_command: ''
    install --mode 0600 ${key} "$PWD/${baseNameOf key}"
    ${openssh}/bin/ssh -i "$PWD/${baseNameOf key}" -p ${forwarded_port} -o BatchMode=yes \
      -o StrictHostKeyChecking=no -o UserKnownHostsFile=rescue_hosts -o ConnectTimeout=5 \
      root@127.0.0.1 ${remote_command}
  '';
  capability_probe = lib.concatStringsSep " && " [
    "test -e /sys/block/sda"
    "test -e /sys/kernel/kexec_loaded"
    "test -d /sys/bus/usb/drivers/usb-storage"
    "echo probe: rescue session > /dev/ttyS0"
  ];
  rescue_command = ''
    ${session ./foreign_code/stranger_key "true"}
    stranger_status=$?
    if [ "$stranger_status" -eq 0 ]; then
      echo "error: flash_rescue: the rescue admitted a stranger" >&2
      exit 1
    fi
    ${session ./foreign_code/owner_key "'${capability_probe}'"}
  '';
in
machine_run.gate {
  name = "flash_rescue";
  inherit machine;
  report_tag = "flash_rescue";
  boot_source = "firmware";
  disk_bus = "ahci";
  firmware_image = flash_image;
  display_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network"
  ];
  boot_report = "Run /init as init process";
  prerequisite_reports = [
    "the menu of the disk has no signature"
    "Falling back to"
  ];
  probe_bound_seconds = 120;
  host_inputs = [
    {
      prompt = "rescue: ready";
      command = rescue_command;
    }
  ];
  success_report = "probe: rescue session";
  error_reports = [ "Press any key to continue" ];
}
