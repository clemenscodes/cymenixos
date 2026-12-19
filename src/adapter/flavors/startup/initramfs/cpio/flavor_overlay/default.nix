{
  coreutils,
  util-linux,
  writeShellApplication,
}:
writeShellApplication {
  name = "flavor-overlay";
  runtimeInputs = [
    coreutils
    util-linux
  ];
  text = builtins.readFile ./flavor_overlay.sh;
}
