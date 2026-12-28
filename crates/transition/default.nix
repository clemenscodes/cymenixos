{
  cargo-nextest,
  libfido2,
  rustPlatform,
  workspace,
}:
rustPlatform.buildRustPackage {
  pname = "cymenixos";
  version = "0.1.0";
  src = workspace.source;
  cargoLock = {
    lockFile = workspace.lock_file;
    outputHashes = {
      "domain_driven_design_application-0.5.0" =
        "sha256-emen88BSdzAm9NUSHKmqabkaR24gCCHAHcAIqYiUGNc=";
      "fido_device-0.1.0" = "sha256-d8c7ies2StxfzYoOq687SVkBuSU5ms5mUdR+YsRYwyw=";
    };
  };
  cargoBuildFlags = [
    "--package"
    "transition_presentation_command_line"
  ];
  buildInputs = [ libfido2 ];
  nativeCheckInputs = [ cargo-nextest ];
  useNextest = true;
  meta.mainProgram = "cymenixos";
}
