{ packages, card_pinentry }:
let
  inherit (packages)
    age
    age-plugin-yubikey
    gnutar
    lib
    libfido2
    makeBinaryWrapper
    openssh
    rage
    runCommand
    ;
  inherit (lib) makeBinPath;
  client_programs = makeBinPath [
    age
    age-plugin-yubikey
    gnutar
    libfido2
    openssh
    rage
  ];
in
program:
runCommand "cymenixos"
  {
    nativeBuildInputs = [ makeBinaryWrapper ];
    meta.mainProgram = "cymenixos";
  }
  ''
    makeBinaryWrapper ${program}/bin/cymenixos "$out/bin/cymenixos" \
      --suffix PATH : ${client_programs} \
      --set PINENTRY_PROGRAM ${card_pinentry}/bin/card-pinentry
  ''
