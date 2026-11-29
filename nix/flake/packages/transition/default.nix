{
  cargo-nextest,
  lib,
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "cymenixos";
  version = "0.1.0";
  src = lib.fileset.toSource {
    root = ../../../..;
    fileset = lib.fileset.unions [
      ../../../../Cargo.toml
      ../../../../Cargo.lock
      ../../../../crates
    ];
  };
  cargoLock.lockFile = ../../../../Cargo.lock;
  cargoBuildFlags = ["--package" "transition_presentation_command_line"];
  nativeCheckInputs = [cargo-nextest];
  useNextest = true;
  meta.mainProgram = "cymenixos";
}
