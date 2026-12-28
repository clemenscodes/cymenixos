{
  cymenixos,
  lib,
  opensc,
  p11-kit,
  pkg-config,
  python3,
  softhsm,
  stdenv,
}:
let
  inherit (lib) getExe;
  token_library = "${softhsm}/lib/softhsm/libsofthsm2.so";
in
stdenv.mkDerivation {
  name = "card_race";
  src = ./.;
  nativeBuildInputs = [
    opensc
    pkg-config
    python3
    softhsm
  ];
  buildInputs = [ p11-kit ];
  env.TOKEN_LIBRARY = token_library;
  buildPhase = ''
    runHook preBuild
    compile() {
      $CC -Wall -Wextra -Werror -fPIC -shared -D_GNU_SOURCE \
        "-DTOKEN_LIBRARY=\"$TOKEN_LIBRARY\"" \
        $(pkg-config --cflags p11-kit-1) "$1.c" -o "$1.so"
    }
    compile simulated_fido2
    compile simulated_token
    mkdir programs
    printf '#!%s\n' ${getExe python3} > programs/simulated_program
    cat simulated_program.py >> programs/simulated_program
    chmod +x programs/simulated_program
    for program in fido2-token fido2-cred ssh pinentry; do
      ln --symbolic simulated_program "programs/$program"
    done
    runHook postBuild
  '';
  doCheck = true;
  checkPhase = ''
    runHook preCheck
    export PATH="$PWD/programs:$PATH"
    export CARD_LIBRARY="$PWD/simulated_fido2.so"
    export TOKEN_MODULE="$PWD/simulated_token.so"
    export DIALOG_PROGRAM="$PWD/programs/pinentry"
    export COMMAND=${getExe cymenixos}
    python3 card_race.py
    runHook postCheck
  '';
  installPhase = ''
    touch "$out"
  '';
}
