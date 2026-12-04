{
  callPackage,
  core,
  machine_run,
  platform,
}:
let
  machines = callPackage ./machines { inherit core machine_run platform; };
  inherit (machines) installation_boot;
  target_boot = {
    attachment = "blank_disks";
    boot_source = "uefi";
    boot_report = "Enter passphrase for";
    probe_bound_seconds = 120;
    console_inputs = [
      {
        prompt = "Enter passphrase for";
        text = machines.passphrase;
      }
    ];
    success_report = "cymenixos login:";
  };
in
machine_run.gate {
  name = "installation";
  machine = machines.installer;
  report_tag = "installation";
  inherit (machines) blank_disks;
  inherit (installation_boot) boot_report success_report probe_bound_seconds;
  subsequent_boots = [ target_boot ];
}
