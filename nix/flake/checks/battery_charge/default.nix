{
  charge_program,
  coreutils,
  lib,
  stdenvNoCC,
}:
let
  inherit (lib) getExe;
in
stdenvNoCC.mkDerivation {
  name = "battery_charge";
  dontUnpack = true;
  nativeBuildInputs = [ coreutils ];
  buildPhase = ''
    runHook preBuild
    bash ${./battery_charge.sh} ${getExe charge_program}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
