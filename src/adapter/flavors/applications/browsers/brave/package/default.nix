{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  wrapGAppsHook3,
  adwaita-icon-theme,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  coreutils,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  gtk4,
  libdrm,
  libGL,
  libgbm,
  libkrb5,
  libpulseaudio,
  libuuid,
  libva,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  libxrender,
  libxscrnsaver,
  libxshmfence,
  libxtst,
  nspr,
  nss,
  pango,
  pipewire,
  qt6,
  snappy,
  udev,
  wayland,
  xdg-utils,
  zlib,
  command_line ? "",
}:
let
  inherit (lib)
    escapeShellArg
    makeBinPath
    makeLibraryPath
    makeSearchPathOutput
    optionalString
    licenses
    sourceTypes
    ;
  version = "1.100.59";
  repository = "https://github.com/brave/brave-browser";
  release = "${repository}/releases/download/v${version}";
  archive = fetchurl {
    url = "${release}/brave-browser_${version}_amd64.deb";
    hash = "sha256-7/KSV8VpdKeddKqMFo1QYlV9o2wMgsjCQS3nD9yxeGE=";
  };
  libraries = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    gtk4
    libdrm
    libGL
    libgbm
    libkrb5
    libpulseaudio
    libuuid
    libva
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxkbcommon
    libxrandr
    libxrender
    libxscrnsaver
    libxshmfence
    libxtst
    nspr
    nss
    pango
    pipewire
    qt6.qtbase
    snappy
    udev
    wayland
    zlib
  ];
  library_directories = makeSearchPathOutput "lib" "lib64" libraries;
  library_path = "${makeLibraryPath libraries}:${library_directories}";
  program_path = makeBinPath libraries;
  helper_path = makeBinPath [
    xdg-utils
    coreutils
  ];
  features = {
    activations = [
      "AcceleratedVideoDecodeLinuxGL"
      "AcceleratedVideoEncoder"
    ];
    deactivations = [
      "OutdatedBuildDetector"
      "UseChromeOSDirectVideoDecoder"
    ];
  };
  command_line_flags = optionalString (command_line != "") ''
    --add-flags ${escapeShellArg command_line}
  '';
  installation = "$out/opt/brave.com/brave";
  applications = "$out/share/applications";
  default_applications = "$out/share/gnome-control-center/default-apps";
in
stdenv.mkDerivation {
  pname = "brave";
  inherit version;
  src = archive;
  dontConfigure = true;
  dontBuild = true;
  dontPatchELF = true;
  doInstallCheck = true;
  nativeBuildInputs = [
    dpkg
    wrapGAppsHook3
  ];
  buildInputs = [
    adwaita-icon-theme
    glib
    gsettings-desktop-schemas
    gtk3
    gtk4
  ];
  installPhase = ''
    runHook preInstall
    mkdir --parents "$out/bin"
    cp --recursive usr/share "$out"
    cp --recursive opt "$out/opt"
    substituteInPlace "${installation}/brave-browser" \
      --replace-fail /bin/bash "${stdenv.shell}" \
      --replace-fail CHROME_WRAPPER WRAPPER
    ln --symbolic "${installation}/brave-browser" "$out/bin/brave"
    interpreter="$(cat "$NIX_CC/nix-support/dynamic-linker")"
    for program in brave chrome_crashpad_handler; do
      patchelf --set-interpreter "$interpreter" \
        --set-rpath "${library_path}" "${installation}/$program"
    done
    substituteInPlace \
      "${applications}/brave-browser.desktop" \
      "${applications}/com.brave.Browser.desktop" \
      --replace-fail /usr/bin/brave-browser-stable "$out/bin/brave"
    substituteInPlace "${default_applications}/brave-browser.xml" \
      --replace-fail /opt/brave.com "$out/opt/brave.com"
    substituteInPlace "${installation}/default-app-block" \
      --replace-fail /opt/brave.com "$out/opt/brave.com"
    for size in 16 24 32 48 64 128 256; do
      icons="$out/share/icons/hicolor/$size"x"$size/apps"
      mkdir --parents "$icons"
      ln --symbolic "${installation}/product_logo_$size.png" \
        "$icons/brave-browser.png"
    done
    for helper in xdg-settings xdg-mime; do
      ln --symbolic --force "${xdg-utils}/bin/$helper" "${installation}/$helper"
    done
    runHook postInstall
  '';
  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${library_path}"
      --prefix PATH : "${program_path}"
      --suffix PATH : "${helper_path}"
      --set CHROME_WRAPPER brave
      ${command_line_flags}
    )
  '';
  installCheckPhase = ''
    "${installation}/brave" --version
  '';
  passthru = { inherit features; };
  meta = {
    description = "Privacy-oriented browser for Desktop and Laptop computers";
    homepage = "https://brave.com/";
    license = licenses.mpl20;
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "brave";
  };
}
