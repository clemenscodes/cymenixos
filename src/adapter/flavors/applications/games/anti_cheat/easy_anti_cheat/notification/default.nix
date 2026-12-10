{ stdenv }:
stdenv.mkDerivation {
  pname = "easy-anti-cheat-notification";
  version = "1";
  dontUnpack = true;
  buildPhase = ''
    "$CC" -shared -fPIC -O2 -Wall -Wextra -Werror \
      -Wl,-soname,libsystemd.so.0 \
      -Wl,--version-script=${./symbols.map} \
      -o libsystemd.so.0 ${./library.c}
  '';
  doCheck = true;
  checkPhase = ''
    "$CC" -O2 -Wall -Wextra -Werror -o notification-check ${./check.c} \
      -L. -l:libsystemd.so.0
    LD_LIBRARY_PATH=. ./notification-check
  '';
  installPhase = ''
    install -D --mode=0755 libsystemd.so.0 "$out/lib/libsystemd.so.0"
  '';
}
