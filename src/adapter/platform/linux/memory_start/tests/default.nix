{ cymenixos, ... }:
let
  inherit (builtins) match;
  memory_start = import ../. {
    packages = cymenixos.packages // {
      writeShellApplication = program: program.text;
    };
  };
  signed = memory_start {
    signature = "/nix/store/a-signature/bin/efi-signature";
  };
  unsigned = memory_start { signature = null; };
  presence = pattern: text: match ".*${pattern}.*" text != null;
  signature_pattern = "/nix/store/a-signature/bin/efi-signature \"[$]memory_directory/kernel.efi\"";
in
[
  {
    name =
      "with EFI variables the system in memory starts once through BootNext from the EFI "
      + "system partition or from /boot after a restart through the init, else through kexec";
    outcome = map (pattern: presence pattern signed) [
      "write_variable BootBF00"
      "write_variable BootNext"
      "load_option 1 \"CymenixOS memory\""
      "/kexec\" --load"
      "sleep 2; reboot"
    ];
    expectation = [
      true
      true
      true
      true
      true
    ];
  }
  {
    name =
      "under Secure Boot the signer of the bootloader signs the kernel of the system in memory, "
      + "and without one the start refuses";
    outcome = {
      signed = presence signature_pattern signed;
      refused = presence "Secure Boot is on and no signer signs the kernel" unsigned;
    };
    expectation = {
      signed = true;
      refused = true;
    };
  }
]
