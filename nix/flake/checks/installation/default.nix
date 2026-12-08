{
  callPackage,
  core,
  emulation,
  platform,
}:
let
  machines = callPackage ./machines { inherit core emulation platform; };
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
        concealment = true;
      }
    ];
    success_report = "cymenixos login:";
  };
in
emulation.gate {
  name = "installation";
  machine = machines.installer;
  report_tag = "installation";
  inherit (machines) blank_disks;
  inherit (installation_boot) boot_report success_report probe_bound_seconds;
  prerequisite_reports = [ machines.provisioning_report ];
  subsequent_boots = [ target_boot ];
}
