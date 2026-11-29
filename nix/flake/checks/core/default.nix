{
  findutils,
  gnugrep,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "core";
  src = source;
  nativeBuildInputs = [
    findutils
    gnugrep
  ];
  buildPhase = ''
    if [ ! -d core ]; then
      echo "[CORE] the tree has no directory core, so the source filter is wrong."
      exit 1
    fi
    find core -type f -name '*.nix' -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/modules"
    if [ ! -s "$NIX_BUILD_TOP/modules" ]; then
      echo "[CORE] core contains no Nix file, so the source filter is wrong."
      exit 1
    fi
    if xargs --null grep --line-number --word-regexp --extended-regexp 'pkgs|packages|nixpkgs|lib' < "$NIX_BUILD_TOP/modules"; then
      echo "[CORE] the lines above name a package set or a library of nixpkgs, and the core receives the module system alone."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
