{
  python3,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "layer";
  src = source;
  nativeBuildInputs = [ python3 ];
  buildPhase = ''
    export PYTHONDONTWRITEBYTECODE=1
    python3 ${./.}/layer_cases.py
    python3 ${./.}/layer_judgment.py .
  '';
  installPhase = ''
    touch "$out"
  '';
}
