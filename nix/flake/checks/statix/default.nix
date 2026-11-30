{
  source,
  statix,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "statix";
  src = source;
  nativeBuildInputs = [ statix ];
  buildPhase = ''
    statix check .
  '';
  installPhase = ''
    touch "$out"
  '';
}
