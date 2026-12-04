{
  coreutils,
  cpio,
  fakeroot,
  findutils,
  gnused,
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
    gnutar
    nix
  ];
  inherit text;
}
