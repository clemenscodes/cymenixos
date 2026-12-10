{
  cairo,
  dbus,
  dpkg,
  fetchurl,
  gdk-pixbuf,
  glib,
  glib-networking,
  gsettings-desktop-schemas,
  gtk3,
  lib,
  libGL,
  libX11,
  libayatana-appindicator,
  libsoup_3,
  libxi,
  makeWrapper,
  python3,
  stdenv,
  webkitgtk_4_1,
}:
let
  installer_host = "https://launcher-public-service-prod06.ol.epicgames.com";
  installer_location = "${installer_host}/launcher/api/installer/download";
  libraries = [
    cairo
    dbus
    gdk-pixbuf
    glib
    gtk3
    libGL
    libX11
    libayatana-appindicator
    libsoup_3
    libxi
    stdenv.cc.cc.lib
    webkitgtk_4_1
  ];
  schema_directory = "${gsettings-desktop-schemas}/share/gsettings-schemas";
  schemas = "${schema_directory}/${gsettings-desktop-schemas.name}";
in
stdenv.mkDerivation {
  pname = "epic-games-launcher";
  version = "0.132.0";
  src = fetchurl {
    url = "${installer_location}/EpicGamesLauncher-x86_64.deb";
    hash = "sha256-LnHe4d+gK9rJmrGDJptTkXm/4bo455rF4iS/Zdog8+8=";
  };
  nativeBuildInputs = [
    dpkg
    makeWrapper
  ];
  dontPatchELF = true;
  dontStrip = true;
  unpackPhase = ''
    dpkg-deb --extract "$src" unpacked
  '';
  installPhase = ''
    mkdir --parents "$out/bin"
    cp --recursive unpacked/usr/lib unpacked/usr/share "$out"
    cp unpacked/usr/bin/EpicGamesLauncher "$out/lib/epic-games-launcher"
    makeWrapper "$out/lib/epic-games-launcher/EpicGamesLauncher" "$out/bin/EpicGamesLauncher" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath libraries} \
      --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules \
      --prefix XDG_DATA_DIRS : ${schemas} \
      --prefix PATH : ${lib.makeBinPath [ python3 ]}
  '';
  meta = {
    description = "The Epic Games Launcher of Epic Games for Linux";
    homepage = "https://launcher.epicgames.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "EpicGamesLauncher";
  };
}
