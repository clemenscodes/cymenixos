{
  desktop-file-utils,
  shared-mime-info,
  writeShellApplication,
}:
let
  inherit (builtins) readFile;
in
writeShellApplication {
  name = "association-cache";
  runtimeInputs = [
    desktop-file-utils
    shared-mime-info
  ];
  text = readFile ./association_cache.sh;
}
