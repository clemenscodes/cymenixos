{
  formatter,
  source,
  stdenvNoCC,
}:
let
  formatter_form = "the form of the formatter of the flake";
in
stdenvNoCC.mkDerivation {
  name = "format";
  src = source;
  nativeBuildInputs = [ formatter ];
  buildPhase = ''
    export HOME="$TMPDIR"
    if ! treefmt --tree-root . --walk filesystem --ci; then
      echo "[FORMAT] the files above differ from ${formatter_form}."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
