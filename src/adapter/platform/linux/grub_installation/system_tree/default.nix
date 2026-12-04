{
  lib,
  sbsigntool,
  stdenvNoCC,
  core_image,
  signature ? null,
}:
let
  inherit (lib) concatMapStrings escapeShellArg optionalString;
  image_presence = signature != null && signature.image != null;
  certificate_check = certificate: ''
    if sbverify --cert ${escapeShellArg certificate} image.efi > /dev/null; then
      verified=1
    fi
  '';
  signature_check = optionalString image_presence ''
    sbattach --detach signature.p7 ${escapeShellArg signature.image}
    cp ${core_image} image.efi
    chmod u+w image.efi
    sbattach --attach signature.p7 image.efi
    verified=0
    ${concatMapStrings certificate_check signature.certificates}if [ "$verified" -ne 1 ]; then
      echo "error: grub-efi-system-tree: no certificate verifies the signature of the image" \
        "for ${core_image}," \
        "sign that image with a key of the database and state it as the image" >&2
      exit 1
    fi
  '';
  installed_image = if image_presence then "image.efi" else core_image;
in
stdenvNoCC.mkDerivation {
  name = "grub-efi-system-tree";
  dontUnpack = true;
  nativeBuildInputs = [ sbsigntool ];
  buildPhase = signature_check;
  installPhase = ''
    install -D --mode=0444 ${installed_image} "$out/EFI/BOOT/BOOTX64.EFI"
  '';
}
