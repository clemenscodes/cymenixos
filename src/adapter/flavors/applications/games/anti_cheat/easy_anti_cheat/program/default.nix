{
  fetchurl,
  lib,
  stdenvNoCC,
}:
let
  service_host = "https://modules-cdn.eac-prod.on.epicgames.com";
  service_location = "${service_host}/service/linux_x64";
in
stdenvNoCC.mkDerivation {
  pname = "easyanticheat-eos";
  version = "0.1.7";
  src = fetchurl {
    url = "${service_location}/easyanticheat_eos_setup";
    hash = "sha256-98oWSxibiBl+2KcEG65UMQ9R2FntJoU8g3A+G+jUWAw=";
  };
  dontUnpack = true;
  dontFixup = true;
  installPhase = ''
    install -D --mode=0755 "$src" "$out/bin/easyanticheat_eos"
  '';
  meta = {
    description = "The service of Easy Anti-Cheat Linux v2 of Epic Games";
    homepage = "https://www.easy.ac/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "easyanticheat_eos";
  };
}
