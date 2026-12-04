{
  coreutils,
  writeShellApplication,
  boot_image,
  core_image,
}:
let
  inherit (builtins) readFile;
  script = readFile ./installation.sh;
in
writeShellApplication {
  name = "grub-bios-installation";
  runtimeInputs = [ coreutils ];
  text = ''
    boot_image=${boot_image}
    core_image=${core_image}
  ''
  + script;
}
