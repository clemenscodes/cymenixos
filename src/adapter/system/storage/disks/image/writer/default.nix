{
  coreutils,
  fakeroot,
  gnused,
  nix,
  util-linux,
  writeShellApplication,
  text,
  transition_program,
}:
writeShellApplication {
  name = "disk-image";
  runtimeInputs = [
    coreutils
    fakeroot
    gnused
    nix
    transition_program
    util-linux
  ];
  inherit text;
}
