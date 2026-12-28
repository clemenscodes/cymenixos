{
  cymenixos,
  lib,
  python3,
  stdenv,
}:
let
  inherit (lib) getExe;
in
stdenv.mkDerivation {
  name = "deployment_wait";
  src = ./.;
  nativeBuildInputs = [ python3 ];
  buildPhase = ''
    runHook preBuild
    $CC -Wall -Wextra -Werror -fPIC -shared -D_GNU_SOURCE \
      simulated_system.c -o simulated_system.so
    mkdir programs
    printf '#!%s\n' ${getExe python3} > programs/simulated_program
    cat simulated_program.py >> programs/simulated_program
    chmod +x programs/simulated_program
    for program in \
      fido2-token nix-store pinentry ssh ssh-keygen ssh-keyscan; do
      ln --symbolic simulated_program "programs/$program"
    done
    runHook postBuild
  '';
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    export PATH="$PWD/programs:$PATH"
    export SYSTEM_LIBRARY="$PWD/simulated_system.so"
    export DIALOG_PROGRAM="$PWD/programs/pinentry"
    export COMMAND=${getExe cymenixos}
    python3 deployment_wait.py
    runHook postCheck
  '';
  installPhase = ''
    touch "$out"
  '';
}
