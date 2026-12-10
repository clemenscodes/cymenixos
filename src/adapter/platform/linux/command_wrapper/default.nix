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
    p11-kit
    runCommand
    yubico-piv-tool
    ;
  inherit (lib) makeBinPath;
  client_programs = makeBinPath [
    age
    age-plugin-yubikey
    gnutar
    libfido2
    openssh
  ];
  card_module = "${yubico-piv-tool}/lib/libykcs11.so";
  client_module = "${p11-kit}/lib/pkcs11/p11-kit-client.so";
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
      --set PINENTRY_PROGRAM ${card_pinentry}/bin/card-pinentry \
      --set PKCS11_MODULE ${card_module} \
      --set PKCS11_CLIENT_MODULE ${client_module}
  ''
