{
  acpica-tools,
  bison,
  cbfstool,
  configuration,
  coreboot-toolchain,
  flash_lock ? false,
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
    "FMDFILE"
    "CBFS_SIZE"
  ];
  blob_pattern = "^CONFIG_(${builtins.concatStringsSep "|" replaced_options})";
  lock_options =
    if flash_lock then
      [
        "BOOTMEDIA_LOCK_CONTROLLER"
        "BOOTMEDIA_LOCK_WHOLE_RO"
        "BOOTMEDIA_SMM_BWP"
      ]
    else
      [ "BOOTMEDIA_LOCK_NONE" ];
  option_line = option: "CONFIG_${option}=y\n";
  option_check = option: "grep --quiet '^CONFIG_${option}=y' .config\n";
  lock_lines = builtins.concatStringsSep "" (map option_line lock_options);
  lock_checks = builtins.concatStringsSep "" (map option_check lock_options);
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
    CONFIG_FMDFILE="${./flash_layout.fmd}"
    ${lock_lines}CONFIGURATION
    make olddefconfig XGCCPATH=${toolchain}/bin/
    ${lock_checks}
    if grep --quiet '^CONFIG_HAVE_IFD_BIN=y' .config; then
      exit 1
    fi
    make -j"$NIX_BUILD_CORES" XGCCPATH=${toolchain}/bin/ BUILD_TIMELESS=1 UPDATED_SUBMODULES=1
  '';
  installPhase = ''
    cp build/coreboot.rom "$out"
  '';
}
