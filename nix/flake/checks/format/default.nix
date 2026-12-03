{
  formatter,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "format";
  src = source;
  nativeBuildInputs = [ formatter ];
  buildPhase = ''
    export HOME="$TMPDIR"
    if ! treefmt --tree-root . --walk filesystem --ci; then
      echo "error: format: files above unformatted"
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
