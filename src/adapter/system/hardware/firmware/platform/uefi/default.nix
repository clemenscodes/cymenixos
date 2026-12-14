{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    ;
  inherit (cymenixos.packages) kmod util-linux writeShellApplication;
  variable_program = writeShellApplication {
    name = "firmware-variables";
    runtimeInputs = [
      kmod
      util-linux
    ];
    text = ''
      variable_directory="$1"
      if [ ! -d "''${variable_directory%/*}" ]; then
        exit 0
      fi
      if mountpoint --quiet "$variable_directory"; then
        exit 0
      fi
      modprobe efivarfs
      mount --types efivarfs efivarfs "$variable_directory"
    '';
  };
  variable_invocation =
    process.invocation "${variable_program}/bin/firmware-variables"
      [ "/sys/firmware/efi/efivars" ];
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "uefi";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation = _: {
    interface = {
      start = "efi_application";
      realization.root = [ { phases.start = [ variable_invocation ]; } ];
    };
  };
}
