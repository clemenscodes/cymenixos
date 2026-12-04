{
  limine,
  writeShellApplication,
}:
writeShellApplication {
  name = "limine-bios-installation";
  runtimeInputs = [ limine ];
  text = ''
    disk="$1"
    partition_number="''${4-}"
    if [ -n "$partition_number" ]; then
      limine bios-install --quiet "$disk" "$partition_number"
    else
      limine bios-install --quiet "$disk"
    fi
  '';
}
