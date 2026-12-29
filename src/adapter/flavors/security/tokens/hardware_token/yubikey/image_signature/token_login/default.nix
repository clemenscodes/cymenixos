{
  p11-kit,
  pkg-config,
  stdenv,
}:
stdenv.mkDerivation {
  name = "token-login";
  src = ./.;
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ p11-kit ];
  buildPhase = ''
    runHook preBuild
    $CC -Wall -Wextra -Werror -O2 -D_GNU_SOURCE $(pkg-config --cflags p11-kit-1) \
      token_login.c -o token-login
    runHook postBuild
  '';
  installPhase = ''
    install -D token-login "$out/bin/token-login"
  '';
  meta.mainProgram = "token-login";
}
