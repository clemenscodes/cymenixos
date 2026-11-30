{
  findutils,
  gnugrep,
  source,
  stdenvNoCC,
}:
let
  filter_error = "so the source filter is wrong.";
  layers = "src/core src/application";
  layer_modules = "find ${layers} -type f -name '*.nix' -print0";
  package_naming = "name a package set or a library of nixpkgs";
  naming_finding = "the lines above ${package_naming},";
in
stdenvNoCC.mkDerivation {
  name = "core";
  src = source;
  nativeBuildInputs = [
    findutils
    gnugrep
  ];
  buildPhase = ''
    for layer in ${layers}; do
      if [ ! -d "$layer" ]; then
        echo "[CORE] the tree has no directory $layer, ${filter_error}"
        exit 1
      fi
    done
    ${layer_modules} | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    if [ ! -s "$NIX_BUILD_TOP/modules" ]; then
      echo "[CORE] the layers contain no Nix file, ${filter_error}"
      exit 1
    fi
    if xargs --null grep --line-number --word-regexp --extended-regexp \
      'pkgs|packages|nixpkgs|lib' < "$NIX_BUILD_TOP/modules"; then
      echo "[CORE] ${naming_finding}" \
        "and the core and the application reach builtins alone."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
