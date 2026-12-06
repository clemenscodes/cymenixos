{
  coreutils,
  fakeroot,
  gnused,
  nix,
  util-linux,
  writeShellApplication,
  text,
  cymenixos,
}:
writeShellApplication {
  name = "disk-image";
  runtimeInputs = [
    coreutils
    fakeroot
    gnused
    cymenixos
    nix
    util-linux
  ];
  inherit text;
}
