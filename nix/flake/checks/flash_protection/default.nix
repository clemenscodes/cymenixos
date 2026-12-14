{
  board_image,
  callPackage,
  cbfstool,
  dropbear,
  gnugrep,
  gnupg,
  lib,
  emulation,
  platform,
  stdenvNoCC,
}:
let
  configuration = callPackage ./board_configuration {
    configuration_source = ./foreign_code/w541_configuration;
  };
  system = lib.recursiveUpdate emulation.system {
    hardware.firmware.flash = {
      adapter = "coreboot";
      signature.public_keys = [ "${./foreign_code/card_public.gpg}" ];
      adapters.coreboot = {
        rescue.authorized_keys = [
          (builtins.readFile ./foreign_code/owner_key.pub)
        ];
        menu.password_hash = "grub.pbkdf2.sha512.10000.AA.BB";
        protection.configuration = "${configuration}";
      };
    };
  };
  machine = platform.machine {
    inherit system;
    flavors = {
      default_flavor = "console";
      console = emulation.console_flavor;
    };
  };
  flash =
    (emulation.machine_outcome machine).interfaces."system.hardware.firmware.flash";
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
    if [ "$layout" != "'BIOS' (read-only, size 12386304, offset 196608)" ]; then
      echo "error: flash_protection: the BIOS of the board is $layout" >&2
      exit 1
    fi
    export GNUPGHOME="$PWD/gnupg"
    mkdir --mode 0700 "$GNUPGHOME"
    gpg --batch --import ${./foreign_code/card_secret.asc}
    dropbearkey -t ed25519 -f host_key
    cp ${board} saved.rom
    chmod u+w saved.rom
    dd if=${./foreign_code/w541_descriptor} of=saved.rom conv=notrunc status=none
    cbfstool saved.rom add -f board_configuration -n marker -t raw
    ${lib.getExe flash.writer} saved.rom flash.rom host_key
    if cbfstool flash.rom print | grep --quiet '^marker '; then
      echo "error: flash_protection: the BIOS of the saved image survived" >&2
      exit 1
    fi
    cbfstool flash.rom print | grep --quiet '^fallback/payload '
    for name in grub.cfg kernel initramfs font.pf2; do
      cbfstool flash.rom extract -n "rescue/$name" -f "rescue-$name"
      cbfstool flash.rom extract -n "rescue/$name.sig" -f "rescue-$name.sig"
      if [ ! -s "rescue-$name" ]; then
        echo "error: flash_protection: rescue/$name of the flash is empty" >&2
        exit 1
      fi
      if ! gpg --batch --verify "rescue-$name.sig" "rescue-$name" 2> "verification-$name.log"; then
        cat "verification-$name.log" >&2
        echo "error: flash_protection: rescue/$name.sig does not verify rescue/$name" >&2
        exit 1
      fi
    done
    echo "flash_protection: the lock is off by default and on with lock, the BIOS is replaced," \
      "and every file of the rescue verifies"
  '';
  installPhase = ''
    touch "$out"
  '';
}
