{
  callPackage,
  efitools,
  image_signature,
  update_verification,
  lib,
  opensc,
  openssl,
  p11-kit,
  pkg-config,
  python3,
  sbsigntool,
  softhsm,
  stdenv,
  unsigned_image,
}:
let
  inherit (lib) getExe;
  token_library = "${softhsm}/lib/softhsm/libsofthsm2.so";
  simulated_token = stdenv.mkDerivation {
    name = "simulated-token";
    src = ./.;
    nativeBuildInputs = [ pkg-config ];
    buildInputs = [ p11-kit ];
    buildPhase = ''
      $CC -Wall -Wextra -Werror -fPIC -shared -D_GNU_SOURCE \
        '-DTOKEN_LIBRARY="${token_library}"' \
        $(pkg-config --cflags p11-kit-1) simulated_token.c -o simulated_token.so
    '';
    installPhase = ''
      install -D simulated_token.so "$out/lib/simulated_token.so"
    '';
  };
  simulated_programs = stdenv.mkDerivation {
    name = "simulated-programs";
    src = ./.;
    dontBuild = true;
    installPhase = ''
      mkdir --parents "$out/bin"
      printf '#!%s\n' ${getExe python3} > "$out/bin/setpriv"
      cat simulated_program.py >> "$out/bin/setpriv"
      chmod +x "$out/bin/setpriv"
      ln --symbolic setpriv "$out/bin/gpg-connect-agent"
      ln --symbolic setpriv "$out/bin/yubico-piv-tool"
    '';
  };
  card_module = "${simulated_token}/lib/simulated_token.so";
  signature = callPackage image_signature {
    inherit card_module;
    card_client_module = card_module;
    gnupg = simulated_programs;
    util-linux = simulated_programs;
    yubico-piv-tool = simulated_programs;
  };
in
stdenv.mkDerivation {
  name = "image_signature";
  src = ./.;
  nativeBuildInputs = [
    efitools
    opensc
    openssl
    python3
    sbsigntool
    softhsm
  ];
  env = {
    SIGNATURE_PROGRAM = getExe signature;
    TOKEN_LIBRARY = token_library;
    UNSIGNED_IMAGE = unsigned_image;
    UPDATE_VERIFICATION = getExe update_verification;
  };
  buildPhase = ''
    runHook preBuild
    python3 image_signature.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
