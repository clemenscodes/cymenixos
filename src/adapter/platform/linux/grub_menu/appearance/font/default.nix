{
  stdenvNoCC,
  grub2,
  file,
  size,
}:
stdenvNoCC.mkDerivation {
  name = "grub-font.pf2";
  dontUnpack = true;
  nativeBuildInputs = [ grub2 ];
  installPhase = ''
    grub-mkfont --size ${toString size} --output "$out" ${file}
  '';
}
