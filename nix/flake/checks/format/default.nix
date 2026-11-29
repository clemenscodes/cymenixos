{
  alejandra,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "format";
  src = source;
  nativeBuildInputs = [alejandra];
  buildPhase = ''
    alejandra --check .
  '';
  installPhase = ''
    touch "$out"
  '';
}
