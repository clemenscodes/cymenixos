{
  btrfs-progs,
  coreutils,
  e2fsprogs,
  fakeroot,
  gnused,
  util-linux,
  writeShellApplication,
  text,
}:
writeShellApplication {
  name = "disk-image";
  runtimeInputs = [
    btrfs-progs
    coreutils
    e2fsprogs
    fakeroot
    gnused
    util-linux
  ];
  inherit text;
}
