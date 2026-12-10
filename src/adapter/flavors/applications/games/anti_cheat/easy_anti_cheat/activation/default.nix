{
  rustPlatform,
  source,
}:
rustPlatform.buildRustPackage {
  pname = "socket-activation";
  version = "0.1.0";
  src = source;
  cargoHash = "sha256-rN0YrNSqj0Kwb8ELG1T3KffLRt7KPcPzxLzFuf5S5us=";
  cargoBuildFlags = [
    "--package"
    "activation_presentation_command_line"
  ];
  doCheck = false;
  meta.mainProgram = "socket-activation";
}
