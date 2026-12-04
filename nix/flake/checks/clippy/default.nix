{
  clippy,
  cymenixos,
}:
cymenixos.overrideAttrs (attributes: {
  pname = "clippy";
  nativeBuildInputs = attributes.nativeBuildInputs ++ [ clippy ];
  buildPhase = ''
    cargo clippy --all-targets --offline --frozen -- --deny warnings
  '';
  doCheck = false;
  installPhase = ''
    touch "$out"
  '';
})
