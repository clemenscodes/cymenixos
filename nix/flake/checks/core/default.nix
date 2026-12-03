{
  findutils,
  gnugrep,
  source,
  stdenvNoCC,
}:
let
  layers = "src/core src/application";
  layer_modules = "find ${layers} -type f -name '*.nix' -print0";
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
        echo "error: core: directory $layer missing"
        exit 1
      fi
    done
    ${layer_modules} | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    if [ ! -s "$NIX_BUILD_TOP/modules" ]; then
      echo "error: core: no Nix file in ${layers}"
      exit 1
    fi
    if xargs --null grep --line-number --word-regexp --extended-regexp \
      'pkgs|packages|nixpkgs|lib' < "$NIX_BUILD_TOP/modules"; then
      echo "error: core: package set or library named above"
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
