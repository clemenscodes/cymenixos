{
  acpica-tools,
  bison,
  cbfstool,
  configuration,
  coreboot-toolchain,
  flex,
  git,
  gnugrep,
  perl,
  pkg-config,
  python3,
  stdenv,
  which,
  zlib,
}:
let
  toolchain = coreboot-toolchain.i386;
  replaced_options = [
    "HAVE_IFD_BIN"
    "HAVE_ME_BIN"
    "HAVE_GBE_BIN"
    "IFD_BIN_PATH"
    "ME_BIN_PATH"
    "GBE_BIN_PATH"
    "BOOTMEDIA_LOCK_NONE"
    "PAYLOAD_"
  ];
  blob_pattern = "^CONFIG_(${builtins.concatStringsSep "|" replaced_options})";
in
stdenv.mkDerivation {
  pname = "coreboot-board";
  inherit (cbfstool) version src;
  nativeBuildInputs = [
    acpica-tools
    bison
    flex
    git
    gnugrep
    perl
    pkg-config
    python3
    which
  ];
  buildInputs = [ zlib ];
  dontConfigure = true;
  postPatch = "patchShebangs util src Makefile*";
  buildPhase = ''
    grep --invert-match --extended-regexp '${blob_pattern}' ${configuration} > .config
    cat >> .config <<CONFIGURATION
    CONFIG_PAYLOAD_NONE=y
    CONFIG_HAVE_IFD_BIN=n
    CONFIG_HAVE_ME_BIN=n
    CONFIG_HAVE_GBE_BIN=n
    CONFIG_BOOTMEDIA_LOCK_CONTROLLER=y
    CONFIG_BOOTMEDIA_LOCK_WHOLE_RO=y
    CONFIG_BOOTMEDIA_SMM_BWP=y
    CONFIGURATION
    make olddefconfig XGCCPATH=${toolchain}/bin/
    grep --quiet '^CONFIG_BOOTMEDIA_LOCK_CONTROLLER=y' .config
    grep --quiet '^CONFIG_BOOTMEDIA_LOCK_WHOLE_RO=y' .config
    grep --quiet '^CONFIG_BOOTMEDIA_SMM_BWP=y' .config
    if grep --quiet '^CONFIG_HAVE_IFD_BIN=y' .config; then
      exit 1
    fi
    make -j"$NIX_BUILD_CORES" XGCCPATH=${toolchain}/bin/ BUILD_TIMELESS=1 UPDATED_SUBMODULES=1
  '';
  installPhase = ''
    cp build/coreboot.rom "$out"
  '';
}
