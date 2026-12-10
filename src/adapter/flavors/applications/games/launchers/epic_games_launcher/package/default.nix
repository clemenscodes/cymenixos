{
  autoPatchelfHook,
  cairo,
  dbus,
  dpkg,
  fetchurl,
  gdk-pixbuf,
  glib,
  gtk3,
  lib,
  libX11,
  libsoup_3,
  stdenv,
  webkitgtk_4_1,
}:
let
  installer_host = "https://launcher-public-service-prod06.ol.epicgames.com";
  installer_location = "${installer_host}/launcher/api/installer/download";
in
stdenv.mkDerivation {
  pname = "epic-games-launcher";
  version = "0.132.0";
  src = fetchurl {
    url = "${installer_location}/EpicGamesLauncher-x86_64.deb";
    hash = "sha256-LnHe4d+gK9rJmrGDJptTkXm/4bo455rF4iS/Zdog8+8=";
  };
  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
  ];
  buildInputs = [
    cairo
    dbus
    gdk-pixbuf
    glib
    gtk3
    libX11
    libsoup_3
    stdenv.cc.cc.lib
    webkitgtk_4_1
  ];
  unpackPhase = ''
    dpkg-deb --extract "$src" unpacked
  '';
  installPhase = ''
    mkdir --parents "$out"
    cp --recursive unpacked/usr/. "$out"
    runHook postInstall
  '';
  appendRunpaths = [ "${placeholder "out"}/lib/epic-games-launcher" ];
  meta = {
    description = "The Epic Games Launcher of Epic Games for Linux";
    homepage = "https://launcher.epicgames.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "EpicGamesLauncher";
  };
}
