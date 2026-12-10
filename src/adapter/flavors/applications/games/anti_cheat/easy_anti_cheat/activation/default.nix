{ stdenv }:
stdenv.mkDerivation {
  pname = "easy-anti-cheat-activation";
  version = "1";
  dontUnpack = true;
  buildPhase = ''
    "$CC" -O2 -Wall -Wextra -Werror \
      -o easy-anti-cheat-activation ${./activation.c}
  '';
  doCheck = true;
  checkPhase = ''
    "$CC" -O2 -Wall -Wextra -Werror -o activation-check ${./check.c}
    ./easy-anti-cheat-activation "$PWD/activation-check" &
    activation_process=$!
    for round in first second; do
      if ! ./activation-check client; then
        echo "error: activation-check: $round connection failed"
        kill "$activation_process"
        exit 1
      fi
    done
    kill "$activation_process"
    echo "activation-check: two connections served on demand"
  '';
  installPhase = ''
    install -D --mode=0755 easy-anti-cheat-activation \
      "$out/bin/easy-anti-cheat-activation"
  '';
  meta.mainProgram = "easy-anti-cheat-activation";
}
