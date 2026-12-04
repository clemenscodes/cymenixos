{
  callPackage,
  cbfstool,
  dropbear,
  gnugrep,
  gnupg,
  lib,
  machine_run,
  platform,
  stdenvNoCC,
}:
let
  configuration = ./foreign_code/w541_configuration;
  system = lib.recursiveUpdate machine_run.system {
    hardware.firmware.flash = {
      adapter = "coreboot";
      rescue.authorized_keys = [
        (builtins.readFile ../flash_rescue/foreign_code/owner_key.pub)
      ];
      signature.public_keys = [ "${../flash_rescue/foreign_code/card_public.gpg}" ];
      menu.password_hash = "grub.pbkdf2.sha512.10000.AA.BB";
      protection.configuration = "${configuration}";
    };
  };
  machine = platform.machine {
    inherit system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor;
    };
  };
  flash =
    (machine_run.machine_outcome machine)
    .interfaces."system.hardware.firmware.flash";
  board_image = ../../../../src/adapter/system/hardware/firmware/flash/coreboot/board_image;
  board = callPackage board_image { inherit configuration; };
  locked_board = callPackage board_image {
    inherit configuration;
    flash_lock = true;
  };
in
stdenvNoCC.mkDerivation {
  name = "flash_protection";
  dontUnpack = true;
  nativeBuildInputs = [
    cbfstool
    dropbear
    gnugrep
    gnupg
  ];
  buildPhase = ''
    cbfstool ${board} extract -n config -f board_configuration -m x86
    cbfstool ${locked_board} extract -n config -f locked_configuration -m x86
    for option in BOOTMEDIA_LOCK_CONTROLLER BOOTMEDIA_LOCK_WHOLE_RO BOOTMEDIA_SMM_BWP; do
      if ! grep --quiet "^CONFIG_$option=y" locked_configuration; then
        echo "error: flash_protection: the locked board lacks $option" >&2
        exit 1
      fi
      if grep --quiet "^CONFIG_$option=y" board_configuration; then
        echo "error: flash_protection: the board without its lock states $option" >&2
        exit 1
      fi
    done
    if ! grep --quiet "^CONFIG_BOOTMEDIA_LOCK_NONE=y" board_configuration; then
      echo "error: flash_protection: the board without its lock locks its flash" >&2
      exit 1
    fi
    layout=$(cbfstool ${board} layout -w | grep "^'BIOS'")
    if [ "$layout" != "'BIOS' (read-only, size 8388608, offset 4194304)" ]; then
      echo "error: flash_protection: the BIOS of the board is $layout" >&2
      exit 1
    fi
    export GNUPGHOME="$PWD/gnupg"
    mkdir --mode 0700 "$GNUPGHOME"
    gpg --batch --import ${../flash_rescue/foreign_code/card_secret.asc}
    dropbearkey -t ed25519 -f host_key
    cp ${board} saved.rom
    chmod u+w saved.rom
    cbfstool saved.rom add -f board_configuration -n marker -t raw
    ${lib.getExe flash.writer} saved.rom flash.rom host_key
    if cbfstool flash.rom print | grep --quiet '^marker '; then
      echo "error: flash_protection: the BIOS of the saved image survived" >&2
      exit 1
    fi
    cbfstool flash.rom print | grep --quiet '^fallback/payload '
    cbfstool flash.rom print | grep --quiet '^rescue/initramfs.sig '
    cbfstool flash.rom print | grep --quiet '^rescue/font.pf2 '
    cbfstool flash.rom print | grep --quiet '^rescue/font.pf2.sig '
    echo "flash_protection: the lock is off by default and on with lock, the BIOS is replaced"
  '';
  installPhase = ''
    touch "$out"
  '';
}
