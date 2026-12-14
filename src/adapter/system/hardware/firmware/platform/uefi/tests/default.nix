{ cymenixos, ... }:
let
  uefi = cymenixos.tree.nodes."system/hardware/firmware/platform".adapters.uefi;
  outcome = uefi.implementation { };
  root_values = cymenixos.linux.field_values [
    "phases"
    "start"
  ];
  invocation_summary = invocation: {
    program = baseNameOf invocation.program;
    target = (builtins.head invocation.arguments).text;
  };
in
[
  {
    name = "a uefi belongs to the platform of the firmware and starts a program of UEFI";
    outcome = {
      port = uefi.port.key;
      inherit (uefi) name realizations kernel_interfaces;
      inherit (outcome.interface) start;
    };
    expectation = {
      port = "system.hardware.firmware.platform";
      name = "uefi";
      realizations = [ "root" ];
      kernel_interfaces = [ "linux" ];
      start = "efi_application";
    };
  }
  {
    name =
      "a uefi offers the root of every flavor the mount of the variables of the firmware"
      + " in the start of the activation";
    outcome = map invocation_summary (
      root_values outcome.interface.realization.root
    );
    expectation = [
      {
        program = "firmware-variables";
        target = "/sys/firmware/efi/efivars";
      }
    ];
  }
]
