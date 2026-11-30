{
  deadnix,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "deadnix";
  src = source;
  nativeBuildInputs = [ deadnix ];
  buildPhase = ''
    deadnix --fail .
  '';
  installPhase = ''
    touch "$out"
  '';
}
