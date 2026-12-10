{
  rustPlatform,
  source,
}:
let
  inherit (builtins) concatStringsSep;
  library_name = "libsystemd.so.0";
  archive_name = "libnotification_presentation_shared_library.a";
  symbol_map = "${source}/nix/flake/packages/notification/foreign_code/symbols.map";
  exported_symbols = [
    "sd_listen_fds"
    "sd_notify"
    "sd_is_socket_unix"
  ];
  symbol_arguments = map (symbol: "-Wl,-u,${symbol}") exported_symbols;
  link_arguments = concatStringsSep " " symbol_arguments;
in
rustPlatform.buildRustPackage {
  pname = "notification";
  version = "0.1.0";
  src = source;
  cargoHash = "sha256-rN0YrNSqj0Kwb8ELG1T3KffLRt7KPcPzxLzFuf5S5us=";
  cargoBuildFlags = [
    "--package"
    "notification_presentation_shared_library"
  ];
  doCheck = false;
  installPhase = ''
    runHook preInstall
    archive_path=$(find target -path "*/release/${archive_name}" -print -quit)
    install -d "$out/lib"
    cc -shared -o "$out/lib/${library_name}" \
      -Wl,-soname,${library_name} \
      -Wl,--version-script=${symbol_map} \
      -Wl,--gc-sections ${link_arguments} \
      "$archive_path" -lgcc_s -lpthread -ldl -lm -lc
    runHook postInstall
  '';
}
