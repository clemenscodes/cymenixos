{
  stdenvNoCC,
  core_image,
}:
stdenvNoCC.mkDerivation {
  name = "grub-efi-system-tree";
  dontUnpack = true;
  installPhase = ''
    install -D --mode=0444 ${core_image} "$out/EFI/BOOT/BOOTX64.EFI"
  '';
}
