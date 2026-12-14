{ stdenvNoCC, modules_closure }:
stdenvNoCC.mkDerivation {
  name = "initramfs-firmware";
  buildCommand = ''
    mkdir "$out"
    if [ -d ${modules_closure}/lib/firmware ]; then
      cp --recursive ${modules_closure}/lib/firmware/. "$out/"
    fi
  '';
}
