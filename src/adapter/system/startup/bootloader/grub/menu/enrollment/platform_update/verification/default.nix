{
  coreutils,
  diffutils,
  efitools,
  openssl,
  writeShellApplication,
}:
let
  inherit (builtins) readFile;
in
writeShellApplication {
  name = "platform-update";
  runtimeInputs = [
    coreutils
    diffutils
    efitools
    openssl
  ];
  text = readFile ./platform_update.sh;
}
