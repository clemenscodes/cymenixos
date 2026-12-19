{
  coreutils,
  cpio,
  fakeroot,
  findutils,
  gnused,
  util-linux,
  gnutar,
  nix,
  writeShellApplication,
  text,
}:
writeShellApplication {
  name = "memory-image";
  runtimeInputs = [
    coreutils
    cpio
    fakeroot
    findutils
    gnused
    util-linux
    gnutar
    nix
  ];
  inherit text;
}
