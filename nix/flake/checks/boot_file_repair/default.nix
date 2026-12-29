{
  callPackage,
  coreutils,
  dosfstools,
  environment_block,
  lib,
  mtools,
  stdenvNoCC,
  vfat_repair,
}:
let
  inherit (lib) getExe;
  environment_program = callPackage environment_block { };
  repair_program = callPackage vfat_repair { };
in
stdenvNoCC.mkDerivation {
  name = "boot_file_repair";
  dontUnpack = true;
  nativeBuildInputs = [
    coreutils
    dosfstools
    mtools
  ];
  buildPhase = ''
    runHook preBuild
    bash ${./boot_file_repair.sh} ${getExe environment_program} ${getExe repair_program}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
