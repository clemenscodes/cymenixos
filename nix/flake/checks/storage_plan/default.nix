{
  callPackage,
  core,
  machine_run,
  platform,
}:
let
  machines = callPackage ../installation/machines {
    inherit core machine_run platform;
  };
  inherit (machines) installation_boot;
  inspection_boot = {
    inherit (installation_boot) boot_report;
    prerequisite_reports = [ "probe: plan nothing to do" ];
    success_report = "probe: install refused contradiction";
  };
in
machine_run.gate {
  name = "storage_plan";
  machine = machines.installer;
  report_tag = "storage_plan";
  inherit (machines) blank_disks;
  inherit (installation_boot) boot_report success_report probe_bound_seconds;
  subsequent_boots = [ inspection_boot ];
}
