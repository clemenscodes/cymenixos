{
  fetchurl,
  makeWrapper,
  squashfsTools,
  stdenvNoCC,
}:
let
  version = "5.4.2";
  server = "https://wootility-updates.ams3.cdn.digitaloceanspaces.com/wootility-linux";
  image = fetchurl {
    url = "${server}/Wootility-${version}.AppImage";
    hash = builtins.concatStringsSep "" [
      "sha512-3n73cnXW81w+7ta6+nnPymEriU9CpfKwX8DFNuxuNMMEBCyL6YgpQ"
      "mxa0qKY6hr9WiiHQyuqvrSe+bXURwv31w=="
    ];
  };
in
stdenvNoCC.mkDerivation {
  pname = "wootility";
  inherit version;
  dontUnpack = true;
  dontFixup = true;
  nativeBuildInputs = [
    makeWrapper
    squashfsTools
  ];
  installPhase = ''
    runHook preInstall
    section_offset=$(od --address-radix=n --format=u8 --skip-bytes=40 --read-bytes=8 ${image})
    section_size=$(od --address-radix=n --format=u2 --skip-bytes=58 --read-bytes=2 ${image})
    section_count=$(od --address-radix=n --format=u2 --skip-bytes=60 --read-bytes=2 ${image})
    image_offset=$((section_offset + section_size * section_count))
    unsquashfs -quiet -no-xattrs -offset "$image_offset" -dest contents ${image}
    install --directory "$out/lib/wootility" "$out/bin"
    cp --recursive contents/. "$out/lib/wootility/"
    rm --recursive --force "$out/lib/wootility/usr" "$out/lib/wootility/AppRun"
    makeWrapper "$out/lib/wootility/wootility" "$out/bin/wootility" \
      --add-flags --ozone-platform-hint=auto
    icon_directory="$out/share/icons/hicolor/512x512/apps"
    install -D --mode 0444 contents/wootility.png "$icon_directory/wootility.png"
    entry="$out/share/applications/wootility.desktop"
    install -D --mode 0444 contents/wootility.desktop "$entry"
    substituteInPlace "$entry" \
      --replace-fail "Exec=AppRun --no-sandbox %U" "Exec=wootility %U"
    runHook postInstall
  '';
}
