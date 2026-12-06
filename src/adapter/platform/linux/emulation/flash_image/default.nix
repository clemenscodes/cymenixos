{
  dropbear,
  gnupg,
  lib,
  stdenvNoCC,
  coreboot_image,
  flash_writer,
  card_secret,
}:
stdenvNoCC.mkDerivation {
  name = "flash.rom";
  dontUnpack = true;
  nativeBuildInputs = [
    dropbear
    gnupg
  ];
  buildPhase = ''
    export GNUPGHOME="$PWD/gnupg"
    mkdir --mode 0700 "$GNUPGHOME"
    gpg --batch --quiet --import ${card_secret}
    dropbearkey -t ed25519 -f host_key
    ${lib.getExe flash_writer} ${coreboot_image} flash.rom host_key
  '';
  installPhase = ''
    cp flash.rom "$out"
  '';
}
