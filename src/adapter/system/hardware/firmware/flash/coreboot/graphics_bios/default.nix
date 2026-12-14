{
  fetchurl,
  geteltorito,
  lib,
  mtools,
  stdenvNoCC,
  uefitool,
  graphics_bios,
}:
let
  inherit (lib) escapeShellArg;
  inherit (graphics_bios) digest image member;
  update_image = fetchurl { inherit (image) url hash; };
  member_location = "boot.img@@${toString member.offset}";
in
stdenvNoCC.mkDerivation {
  name = "graphics-bios.bin";
  dontUnpack = true;
  outputHashMode = "flat";
  outputHashAlgo = "sha256";
  outputHash = digest;
  nativeBuildInputs = [
    geteltorito
    mtools
    uefitool
  ];
  buildPhase = ''
    geteltorito -o boot.img ${update_image}
    mcopy -i ${member_location} ${escapeShellArg "::/${member.path}"} firmware.bin
    uefiextract firmware.bin all
    shopt -s globstar
    for body in firmware.bin.dump/**/body.bin; do
      if [ "$(sha256sum "$body" | cut --delimiter " " --fields 1)" = ${digest} ]; then
        cp "$body" "$out"
        exit 0
      fi
    done
    echo "error: graphics-bios: no option ROM with the digest ${digest}" >&2
    exit 1
  '';
}
