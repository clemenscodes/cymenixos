{
  stdenvNoCC,
  limine,
}:
stdenvNoCC.mkDerivation {
  name = "limine-trees";
  dontUnpack = true;
  installPhase = ''
    install -D --mode=0444 ${limine}/share/limine/BOOTX64.EFI \
      "$out/efi_system/EFI/BOOT/BOOTX64.EFI"
    install -D --mode=0444 ${limine}/share/limine/limine-bios.sys \
      "$out/boot/limine/limine-bios.sys"
  '';
}
