{
  card_pinentry,
  coreutils,
  forwarded_signature,
  glibcLocales,
  gnupg,
  lib,
  packages,
  python3,
  stdenv,
  writeShellApplication,
}:
let
  inherit (lib) getExe;
  simulated_programs = stdenv.mkDerivation {
    name = "simulated-programs";
    src = ./.;
    dontBuild = true;
    installPhase = ''
      mkdir --parents "$out/bin"
      for program in pinentry reader; do
        printf '#!%s\n' ${getExe python3} > "$out/bin/$program"
        cat "simulated_$program.py" >> "$out/bin/$program"
        chmod +x "$out/bin/$program"
      done
    '';
  };
  pinentry = import card_pinentry {
    inherit packages;
    identifier_variables = [ ];
    display_prompt = "${simulated_programs}/bin/pinentry";
  };
  agent_pinentry = writeShellApplication {
    name = "agent-pinentry";
    text = ''
      export CARD_LOCAL_PINENTRY=${simulated_programs}/bin/pinentry
      exec ${getExe pinentry}
    '';
  };
in
stdenv.mkDerivation {
  name = "card_insertion";
  src = ./.;
  nativeBuildInputs = [
    coreutils
    gnupg
    python3
  ];
  env = {
    LOCALE_ARCHIVE = "${glibcLocales}/lib/locale/locale-archive";
    AGENT_PINENTRY = getExe agent_pinentry;
    READER_PROGRAM = "${simulated_programs}/bin/reader";
    SIGNATURE_PROGRAM = getExe forwarded_signature;
  };
  buildPhase = ''
    runHook preBuild
    python3 card_insertion.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
