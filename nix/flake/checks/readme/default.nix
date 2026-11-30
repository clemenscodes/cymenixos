{
  findutils,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "readme";
  src = source;
  nativeBuildInputs = [ findutils ];
  buildPhase = ''
    find . -type f \( -name default.nix -or -name Cargo.toml \) -print0 \
      | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    absence_count=0
    while IFS= read -r -d "" module; do
      directory=$(dirname "$module")
      if [ ! -f "$directory/README.md" ]; then
        echo "[README] $directory has a module and no README.md beside it."
        absence_count=$((absence_count + 1))
      fi
    done < "$NIX_BUILD_TOP/modules"
    if [ "$absence_count" != 0 ]; then
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
