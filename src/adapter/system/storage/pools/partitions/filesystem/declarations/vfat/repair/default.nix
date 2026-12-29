{
  dosfstools,
  util-linux,
  writeShellApplication,
}:
writeShellApplication {
  name = "vfat-repair";
  runtimeInputs = [
    dosfstools
    util-linux
  ];
  text = builtins.readFile ./vfat_repair.sh;
}
