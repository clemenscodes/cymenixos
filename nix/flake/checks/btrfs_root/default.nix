{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (packages) lib util-linux;
  inherit (core) process;
  inherit (machine_run) report_invocation rest_invocation successor_step;
  findmnt = "${util-linux}/bin/findmnt";
  mount_check =
    mount_point: options:
    process.invocation findmnt (
      [
        "--types"
        "btrfs"
        "--mountpoint"
        mount_point
      ]
      ++ options
    );
  root_check = mount_check "/" [ ];
  home_check = mount_check "/home" [
    "--options"
    "subvol=/home"
  ];
  home_text = "probe: /home on subvolume home";
  root_report = report_invocation "probe: root on btrfs";
  home_report = report_invocation home_text;
  probe_steps = [
    (successor_step "root_check" root_check [ ])
    (successor_step "root_report" root_report [ "root_check" ])
    (successor_step "home_check" home_check [ "root_report" ])
    (successor_step "home_report" home_report [ "home_check" ])
  ];
  btrfs_file_system = {
    adapter = "btrfs";
    adapters.btrfs.subvolumes.home.mount_point = "/home";
  };
  btrfs_system = lib.recursiveUpdate machine_run.system {
    storage.pools.system.partitions.root.filesystem = btrfs_file_system;
  };
  probe_flavor = lib.recursiveUpdate machine_run.console_flavor {
    services.programs.root_probe = {
      adapter = "plan";
      output = "console";
      steps = probe_steps;
      handoff = rest_invocation;
      rescue = rest_invocation;
    };
  };
  machine = platform.machine {
    system = btrfs_system;
    flavors = {
      default_flavor = "console";
      console = probe_flavor;
    };
  };
in
machine_run.gate {
  name = "btrfs_root";
  inherit machine;
  report_tag = "btrfs_root";
  success_report = home_text;
}
