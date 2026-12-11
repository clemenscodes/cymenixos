{ cymenixos, ... }:
let
  inherit (builtins) match;
  memory_start = import ../. {
    packages = cymenixos.packages // {
      writeShellApplication = program: program.text;
    };
  };
  directories = {
    system_directory = "/efi";
    boot_directory = "/boot";
  };
  signed = memory_start (
    directories
    // {
      signature = "/nix/store/a-signature/bin/efi-signature";
    }
  );
  unsigned = memory_start (directories // { signature = null; });
  undeclared = memory_start {
    signature = null;
    system_directory = null;
    boot_directory = "/";
  };
  presence = pattern: text: match ".*${pattern}.*" text != null;
  signature_pattern = "/nix/store/a-signature/bin/efi-signature \"[$]memory_directory/kernel.efi\"";
in
[
  {
    name =
      "the start places the system in memory on the EFI system partition the bootloader of the"
      + " machine declares, and searches no other place";
    outcome = {
      declared = presence "system_directory=\"/efi\"" signed;
      undeclared = presence "system_directory=\"\"" undeclared;
      search = presence "/boot/efi" signed;
    };
    expectation = {
      declared = true;
      undeclared = true;
      search = false;
    };
  }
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
      "on a machine whose own start mounts no EFI variables, the start mounts them first, so "
      + "an older running system still starts the system in memory through the firmware";
    outcome = map (pattern: presence pattern signed) [
      "modprobe efivarfs"
      "mount --types efivarfs efivarfs \"[$]variable_directory\""
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name =
      "an init without the step kexec_start does not restart into itself: "
      + "the start runs the loaded kernel itself";
    outcome = map (pattern: presence pattern signed) [
      "grep --quiet kexec_start /etc/runit/3"
      "kexec[\\]\" --exec"
    ];
    expectation = [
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
