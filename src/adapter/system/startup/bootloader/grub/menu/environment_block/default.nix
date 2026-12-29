{
  coreutils,
  diffutils,
  writeShellApplication,
}:
writeShellApplication {
  name = "boot-environment";
  runtimeInputs = [
    coreutils
    diffutils
  ];
  text = builtins.readFile ./boot_environment.sh;
}
