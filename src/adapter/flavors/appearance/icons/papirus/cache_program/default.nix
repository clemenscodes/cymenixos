{
  coreutils,
  gtk3,
  writeShellApplication,
}:
let
  inherit (builtins) readFile;
in
writeShellApplication {
  name = "icon-cache";
  runtimeInputs = [
    coreutils
    gtk3.out
  ];
  text = readFile ./icon_cache.sh;
}
