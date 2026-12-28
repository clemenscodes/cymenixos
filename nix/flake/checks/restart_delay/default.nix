{
  coreutils,
  finish_programs,
  lib,
  runit,
  stdenvNoCC,
}:
let
  inherit (lib) escapeShellArgs getExe;
  program_paths = map getExe finish_programs;
in
stdenvNoCC.mkDerivation {
  name = "restart_delay";
  dontUnpack = true;
  nativeBuildInputs = [
    coreutils
    runit
  ];
  buildPhase = ''
    runHook preBuild
    bash ${./restart_delay.sh} ${escapeShellArgs program_paths}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
