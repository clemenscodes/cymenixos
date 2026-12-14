{ binutils, stdenvNoCC }:
name: source:
let
  program = stdenvNoCC.mkDerivation {
    name = "early-${name}";
    dontUnpack = true;
    dontFixup = true;
    nativeBuildInputs = [ binutils ];
    installPhase = ''
      install -D --mode 0755 ${source} "$out/bin/${name}"
      strip "$out/bin/${name}"
    '';
  };
in
"${program}/bin/${name}"
