{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
let
  location = ''FILENAME ":" FNR ": " length'';
  finding = ''print "error: line: " ${location} " characters"; line_excess = 1'';
in
stdenvNoCC.mkDerivation {
  name = "line";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    if ! find . -type f -name '*.nix' -not -path '*/foreign_code/*' -exec awk '
      length > 100 { ${finding} }
      END { exit line_excess }
    ' {} +; then
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
