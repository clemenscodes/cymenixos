{
  alsa-lib,
  cairo,
  cups,
  dbus,
  dpkg,
  eudev,
  fetchurl,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  glib-networking,
  gmp,
  gnutls,
  gsettings-desktop-schemas,
  gtk3,
  lib,
  libayatana-appindicator,
  libdrm,
  libgcrypt,
  libkrb5,
  libopus,
  libpulseaudio,
  libsoup_3,
  libusb1,
  libX11,
  libxcomposite,
  libxcursor,
  libxext,
  libxfixes,
  libxi,
  libxinerama,
  libxrandr,
  libxrender,
  libxxf86vm,
  makeWrapper,
  pcsclite,
  pipewire,
  python3,
  stdenv,
  vendor_neutral_dispatch,
  v4l-utils,
  vulkan_loader,
  wayland,
  web_engine,
  keyboard_variables ? [ ],
  graphics_driver_directories ? [ ],
}:
let
  registry_argument = lib.concatMapStrings (
    variable: " \\\n  --set-default ${variable.name} ${variable.value}"
  ) keyboard_variables;
  version = "0.139.0";
  build = "${version}%2Bg4a988bb";
  installer_host = "https://content-download-egs.distro.on.epicgames.com";
  installer_location = "${installer_host}/Builds/EGLv2/${build}/Linux";
  wine_libraries = [
    alsa-lib
    cups
    eudev
    fontconfig
    freetype
    gmp
    gnutls
    libdrm
    libgcrypt
    libkrb5
    libopus
    libpulseaudio
    libusb1
    libxcomposite
    libxcursor
    libxext
    libxfixes
    libxinerama
    libxrandr
    libxrender
    libxxf86vm
    pcsclite
    pipewire
    v4l-utils
    vulkan_loader
    wayland
  ];
  launcher_libraries = [
    cairo
    dbus
    gdk-pixbuf
    glib
    gtk3
    vendor_neutral_dispatch
    libX11
    libayatana-appindicator
    libsoup_3
    libxi
    stdenv.cc.cc.lib
    web_engine
  ];
  library_path = lib.concatStringsSep ":" (
    [ (lib.makeLibraryPath (launcher_libraries ++ wine_libraries)) ]
    ++ graphics_driver_directories
  );
  schema_directory = "${gsettings-desktop-schemas}/share/gsettings-schemas";
  schemas = "${schema_directory}/${gsettings-desktop-schemas.name}";
in
stdenv.mkDerivation {
  pname = "epic-games-launcher";
  inherit version;
  src = fetchurl {
    url = "${installer_location}/EpicGamesLauncher-x86_64.deb";
    hash = "sha256-9pkGu0u60zAeh328FZ4/CwfV0SvFeRVztNmXx9qByXM=";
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
      --prefix LD_LIBRARY_PATH : ${library_path} \
      --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules \
      --prefix XDG_DATA_DIRS : ${schemas} \
      --prefix PATH : ${lib.makeBinPath [ python3 ]}${registry_argument}
  '';
  meta = {
    description = "The Epic Games Launcher of Epic Games for Linux";
    homepage = "https://launcher.epicgames.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "EpicGamesLauncher";
  };
}
