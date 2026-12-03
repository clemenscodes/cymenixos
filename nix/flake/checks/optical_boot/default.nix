{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib util-linux;
  inherit (lib) recursiveUpdate;
  inherit (core) process;
  inherit (machine_run) report_invocation rest_invocation successor_step;
  overlay_check = process.invocation "${util-linux}/bin/findmnt" [
    "--types"
    "overlay"
    "--mountpoint"
    "/"
  ];
  overlay_text = "probe: root on overlay";
  overlay_report = report_invocation overlay_text;
  probe_steps = [
    (successor_step "overlay_check" overlay_check [ ])
    (successor_step "overlay_report" overlay_report [ "overlay_check" ])
  ];
  optical_system = recursiveUpdate machine_run.system {
    hardware.firmware.platform.adapter = "bios";
    startup.bootloader.adapter = "grub_bios";
    storage = {
      pools.system = {
        adapter = "iso9660";
        partitions.root.filesystem.adapter = "squashfs";
      };
      disks.adapter = "optical_image";
    };
  };
  probe_flavor = recursiveUpdate machine_run.console_flavor {
    services.programs.root_probe = {
      adapter = "plan";
      output = "console";
      steps = probe_steps;
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  machine = platform.machine {
    system = optical_system;
    flavors = {
      default_flavor = "console";
      console = probe_flavor;
    };
  };
in
machine_run.gate {
  name = "optical_boot";
  inherit machine;
  boot_source = "optical_disc";
  report_tag = "optical_boot";
  prerequisite_reports = [ overlay_text ];
  success_report = "cymenixos login:";
}
