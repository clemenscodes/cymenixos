{
  emulator,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "qemu-firmware-descriptors";
  dontUnpack = true;
  buildPhase = ''
    mkdir --parents "$out"
    for descriptor in "${emulator}/share/qemu/firmware/"*.json; do
      target="$out/$(basename "$descriptor")"
      expression="s|${emulator}/share/qemu/|/usr/share/qemu/|g"
      sed "$expression" "$descriptor" > "$target"
    done
  '';
  dontInstall = true;
}
