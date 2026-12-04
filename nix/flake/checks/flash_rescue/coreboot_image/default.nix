{
  acpica-tools,
  bison,
  cbfstool,
  coreboot-toolchain,
  flex,
  git,
  perl,
  pkg-config,
  python3,
  stdenv,
  which,
  zlib,
}:
let
  toolchain = coreboot-toolchain.i386;
in
stdenv.mkDerivation {
  pname = "coreboot-qemu";
  inherit (cbfstool) version src;
  nativeBuildInputs = [
    acpica-tools
    bison
    flex
    git
    perl
    pkg-config
    python3
    which
  ];
  buildInputs = [ zlib ];
  dontConfigure = true;
  postPatch = "patchShebangs util src Makefile*";
  buildPhase = ''
    cat > defconfig <<CONFIGURATION
    CONFIG_VENDOR_EMULATION=y
    CONFIG_BOARD_EMULATION_QEMU_X86_I440FX=y
    CONFIG_COREBOOT_ROMSIZE_KB_16384=y
    CONFIG_PAYLOAD_NONE=y
    CONFIGURATION
    make defconfig KBUILD_DEFCONFIG=defconfig XGCCPATH=${toolchain}/bin/
    make -j"$NIX_BUILD_CORES" XGCCPATH=${toolchain}/bin/ BUILD_TIMELESS=1 UPDATED_SUBMODULES=1
  '';
  installPhase = ''
    cp build/coreboot.rom "$out"
  '';
}
