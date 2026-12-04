{
  callPackage,
  dropbear,
  gnupg,
  lib,
  machine_run,
  platform,
  stdenvNoCC,
}:
let
  board_platform = platform.extension [ ../src/adapter ];
  system = lib.recursiveUpdate machine_run.system {
    hardware.model.adapter = "sata_board";
    startup.bootloader.adapters.grub_libreboot.signature.public_keys = [
      "${../foreign_code/card_public.gpg}"
    ];
    hardware.firmware.flash = {
      adapter = "coreboot";
      rescue.authorized_keys = [ (builtins.readFile ../foreign_code/owner_key.pub) ];
      signature.public_keys = [ "${../foreign_code/card_public.gpg}" ];
      menu.password_hash = builtins.concatStringsSep "" [
        "grub.pbkdf2.sha512.10000."
        "462C9D97A1A8ADA83CABCFF0BD8D21CED421C26C61203F9952D98852FD4377830456186E6D53EABB4"
        "9D7A04044C4B38814479152C10F12107F68EBB079A98D5A."
        "A7195F805A6C68F8142F654F6C301E8302D8E0093C0234513F6942FF21084154ADB747A5FE1997636"
        "2311C04D7CC3A9A40DE309E05FFDAAAE93C1AD62E464369"
      ];
    };
  };
  machine = board_platform.machine {
    inherit system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
  flash =
    (machine_run.machine_outcome machine)
    .interfaces."system.hardware.firmware.flash";
  saved_image = callPackage ../coreboot_image { };
  flash_image = stdenvNoCC.mkDerivation {
    name = "flash-rescue-image";
    dontUnpack = true;
    nativeBuildInputs = [
      dropbear
      gnupg
    ];
    buildPhase = ''
      export GNUPGHOME="$PWD/gnupg"
      mkdir --mode 0700 "$GNUPGHOME"
      gpg --batch --import ${../foreign_code/card_secret.asc}
      dropbearkey -t ed25519 -f host_key
      ${lib.getExe flash.writer} ${saved_image} flash.rom host_key
    '';
    installPhase = ''
      cp flash.rom "$out"
    '';
  };
in
{
  inherit machine flash_image;
}
