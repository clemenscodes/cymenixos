{
  findutils,
  rustfmt,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "rustfmt";
  src = source;
  nativeBuildInputs = [findutils rustfmt];
  buildPhase = ''
    find crates -type f -name '*.rs' -exec rustfmt --check --edition 2024 {} +
  '';
  installPhase = ''
    touch "$out"
  '';
}
