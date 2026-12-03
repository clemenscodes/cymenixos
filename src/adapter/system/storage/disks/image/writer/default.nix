{
  coreutils,
  fakeroot,
  gnused,
  nix,
  util-linux,
  writeShellApplication,
  text,
}:
writeShellApplication {
  name = "disk-image";
  runtimeInputs = [
    coreutils
    fakeroot
    gnused
    nix
    util-linux
  ];
  inherit text;
}
