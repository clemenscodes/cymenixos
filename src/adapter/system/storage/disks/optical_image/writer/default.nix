{
  coreutils,
  fakeroot,
  gnused,
  util-linux,
  writeShellApplication,
  xorriso,
  text,
}:
writeShellApplication {
  name = "optical-image";
  runtimeInputs = [
    coreutils
    fakeroot
    gnused
    util-linux
    xorriso
  ];
  inherit text;
}
