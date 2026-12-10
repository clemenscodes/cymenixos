{
  cargo,
  lld,
  rustc,
  rustPlatform,
  source,
  stdenv,
}:
let
  inherit (rustPlatform) fetchCargoVendor rustLibSrc;
  target = "x86_64-unknown-uefi";
  crate_name = "volume_presentation_driver";
  image_name = "volume_driver_x64.efi";
  crate_dependencies = fetchCargoVendor {
    src = source;
    hash = "sha256-rvnL6qjyWTbTxawv1dpm53wDN6CU+vEOPcAKt4LEhNU=";
  };
in
stdenv.mkDerivation {
  pname = "volume-driver";
  version = "0.1.0";
  src = source;
  nativeBuildInputs = [
    cargo
    rustc
  ];
  RUSTC_BOOTSTRAP = "1";
  __CARGO_TESTS_ONLY_SRC_ROOT = "${rustLibSrc}";
  CARGO_TARGET_X86_64_UNKNOWN_UEFI_LINKER = "${lld}/bin/lld-link";
  CARGO_TARGET_X86_64_UNKNOWN_UEFI_RUSTFLAGS = "-C link-arg=/subsystem:efi_boot_service_driver";
  buildPhase = ''
    dependency_directory="$NIX_BUILD_TOP/dependencies"
    mkdir --parents "$dependency_directory" .cargo
    for crate in ${crate_dependencies}/* ${rustLibSrc}/vendor/*; do
      crate_name=$(basename "$crate")
      if [ ! -e "$dependency_directory/$crate_name" ]; then
        ln --symbolic "$crate" "$dependency_directory/$crate_name"
      fi
    done
    cat > .cargo/config.toml <<END
    [source.crates-io]
    replace-with = "firmware-dependencies"

    [source.firmware-dependencies]
    directory = "$dependency_directory"
    END
    cargo build --release --offline --frozen --target ${target} \
      -Zbuild-std=core,alloc,compiler_builtins \
      -Zbuild-std-features=compiler-builtins-mem \
      --package ${crate_name}
  '';
  installPhase = ''
    install -D "target/${target}/release/${crate_name}.efi" \
      "$out/lib/volume-driver/${image_name}"
  '';
}
