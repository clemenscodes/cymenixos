{
  coreutils,
  forwarded_signature,
  lib,
  python3,
  stdenv,
}:
let
  inherit (lib) getExe;
  simulated_gnupg = stdenv.mkDerivation {
    name = "simulated-gnupg";
    src = ./.;
    dontBuild = true;
    installPhase = ''
      mkdir --parents "$out/bin"
      printf '#!%s\n' ${getExe python3} > "$out/bin/gpg"
      cat simulated_gnupg.py >> "$out/bin/gpg"
      chmod +x "$out/bin/gpg"
      ln --symbolic gpg "$out/bin/gpgconf"
      ln --symbolic gpg "$out/bin/gpg-connect-agent"
    '';
  };
  signature = forwarded_signature.override {
    agent_names = [ "nani" ];
    gnupg = simulated_gnupg;
  };
in
stdenv.mkDerivation {
  name = "signature_race";
  src = ./.;
  nativeBuildInputs = [
    coreutils
    python3
  ];
  env.SIGNATURE_PROGRAM = getExe signature;
  buildPhase = ''
    runHook preBuild
    python3 signature_race.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
