{
  coreutils,
  gawk,
  lib,
  nvidia-modprobe,
  writeShellApplication,
  writeTextDir,
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (lib) getExe';
  device_program = writeShellApplication {
    name = "nvidia-devices";
    runtimeInputs = [
      gawk
      nvidia-modprobe
    ];
    text = readFile ./devices.sh;
  };
  placeholders = [
    "@mkdir@"
    "@devices@"
    "@modprobe@"
  ];
  programs = [
    (getExe' coreutils "mkdir")
    (getExe' device_program "nvidia-devices")
    (getExe' nvidia-modprobe "nvidia-modprobe")
  ];
  rule_text = replaceStrings placeholders programs (
    readFile ../foreign_code/nvidia.rules
  );
in
writeTextDir "lib/udev/rules.d/60-nvidia.rules" rule_text
