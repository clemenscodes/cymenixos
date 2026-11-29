{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "comment";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    if ! find . -type f \( -name '*.nix' -or -name '*.sh' \) -exec awk '
      FNR == 1 && /^#!/ { next }
      /^[[:space:]]*#/ { print "[COMMENT] " FILENAME ":" FNR ": " $0; comment = 1 }
      END { exit comment }
    ' {} +; then
      echo "[COMMENT] the lines above are comments, and code contains no comments."
      exit 1
    fi
    if ! find . -type f -name '*.rs' -exec awk '
      /^[[:space:]]*\/\// { print "[COMMENT] " FILENAME ":" FNR ": " $0; comment = 1 }
      END { exit comment }
    ' {} +; then
      echo "[COMMENT] the lines above are comments, and a crate contains no comments."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
