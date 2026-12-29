{ stdenv }:
stdenv.mkDerivation {
  name = "driver-digests";
  src = ./.;
  buildPhase = ''
    runHook preBuild
    $CC -Wall -Wextra -Werror -O2 driver_digests.c -o driver-digests
    runHook postBuild
  '';
  installPhase = ''
    install -D driver-digests "$out/bin/driver-digests"
  '';
  meta.mainProgram = "driver-digests";
}
