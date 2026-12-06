{
  qemu_kvm,
  coreboot-toolchain,
  fetchgit,
  stdenv,
  writeText,
}:
let
  toolchain = coreboot-toolchain.i386;
  verified_boot = fetchgit {
    url = "https://review.coreboot.org/vboot.git";
    rev = "5c360ef458b0a013d8a6d47724bb0fffb5accbcf";
    hash = "sha256-BZdyUPa9RD2txjFfgcyEQEG+Z6yPJpXRdwTe1ExwaSs=";
  };
  board_configuration = writeText "defconfig" ''
    CONFIG_VENDOR_EMULATION=y
    CONFIG_BOARD_EMULATION_QEMU_X86_I440FX=y
    CONFIG_COREBOOT_ROMSIZE_KB_16384=y
    CONFIG_PAYLOAD_NONE=y
    CONFIG_GENERIC_LINEAR_FRAMEBUFFER=y
  '';
in
stdenv.mkDerivation {
  name = "coreboot-qemu.rom";
  inherit (toolchain) src;
  dontConfigure = true;
  makeFlags = [
    "XGCCPATH=${toolchain}/bin/"
    "BUILD_TIMELESS=1"
  ];
  enableParallelBuilding = true;
  postPatch = ''
      rm --recursive 3rdparty/vboot
      cp --recursive ${verified_boot} 3rdparty/vboot
      chmod --recursive u+w 3rdparty/vboot
      patchShebangs util
      substituteInPlace src/acpi/acpi.c \
        --replace-fail '		acpi_create_ssdt_generator(ssdt, NULL);
    ' '''
      cp ${board_configuration} defconfig
      make defconfig KBUILD_DEFCONFIG=defconfig
  '';
  postBuild = ''
    build/cbfstool build/coreboot.rom add -f ${qemu_kvm}/share/qemu/vgabios-virtio.bin \
      -n pci1af4,1050.rom -t optionrom
  '';
  installPhase = ''
    cp build/coreboot.rom "$out"
  '';
}
