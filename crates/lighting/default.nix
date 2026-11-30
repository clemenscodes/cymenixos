{
  cargo-nextest,
  rustPlatform,
  workspace,
}:
rustPlatform.buildRustPackage {
  pname = "cymenixos-lighting";
  version = "0.1.0";
  src = workspace.source;
  cargoLock.lockFile = workspace.lock_file;
  cargoBuildFlags = [
    "--package"
    "lighting_presentation_command_line"
  ];
  nativeCheckInputs = [ cargo-nextest ];
  useNextest = true;
  meta.mainProgram = "cymenixos-lighting";
}
