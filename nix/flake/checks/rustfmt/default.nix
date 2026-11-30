{
  findutils,
  rustfmt,
  source,
  stdenvNoCC,
}:
let
  check_command = "rustfmt --check --edition 2024";
in
stdenvNoCC.mkDerivation {
  name = "rustfmt";
  src = source;
  nativeBuildInputs = [
    findutils
    rustfmt
  ];
  buildPhase = ''
    find crates -type f -name '*.rs' -exec ${check_command} {} +
  '';
  installPhase = ''
    touch "$out"
  '';
}
