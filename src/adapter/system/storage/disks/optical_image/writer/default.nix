{
  coreutils,
  fakeroot,
  gnused,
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
    xorriso
  ];
  inherit text;
}
