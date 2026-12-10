{ stdenv }:
stdenv.mkDerivation {
  pname = "easy-anti-cheat-activation";
  version = "1";
  dontUnpack = true;
  buildPhase = ''
    "$CC" -O2 -Wall -Wextra -Werror \
      -o easy-anti-cheat-activation ${./activation.c}
  '';
  installPhase = ''
    install -D --mode=0755 easy-anti-cheat-activation \
      "$out/bin/easy-anti-cheat-activation"
  '';
  meta.mainProgram = "easy-anti-cheat-activation";
}
