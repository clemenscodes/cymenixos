{
  limine,
  writeShellApplication,
}:
writeShellApplication {
  name = "limine-bios-installation";
  runtimeInputs = [ limine ];
  text = ''
    disk="$1"
    partition_index="''${4-}"
    if [ -n "$partition_index" ]; then
      limine bios-install --quiet "$disk" "$partition_index"
    else
      limine bios-install --quiet "$disk"
    fi
  '';
}
