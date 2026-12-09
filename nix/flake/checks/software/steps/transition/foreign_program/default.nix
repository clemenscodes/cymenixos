{ patchelf, stdenv }:
let
  loader = "/lib64/ld-linux-x86-64.so.2";
in
stdenv.mkDerivation {
  name = "foreign-program";
  src = ./main.c;
  dontUnpack = true;
  nativeBuildInputs = [ patchelf ];
  buildPhase = ''
    $CC "$src" -o foreign
    patchelf --set-interpreter ${loader} --remove-rpath foreign
  '';
  installPhase = ''
    install -D foreign "$out/bin/foreign"
  '';
}
