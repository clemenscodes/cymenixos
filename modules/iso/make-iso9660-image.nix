{
  lib,
  stdenv,
  callPackage,
  closureInfo,
  xorriso,
  syslinux,
  libossp_uuid,
  squashfsTools,
  isoName ? "cd.iso",
  contents,
  storeContents ? [],
  squashfsContents ? [],
  squashfsCompression ? "xz -Xdict-size 100%",
  bootable ? false,
  efiBootable ? false,
  usbBootable ? false,
  bootImage ? "",
  efiBootImage ? "",
  isohybridMbrImage ? "",
  compressImage ? false,
  zstd,
  volumeID ? "",
}:
assert bootable -> bootImage != "";
assert efiBootable -> efiBootImage != "";
assert usbBootable -> isohybridMbrImage != ""; let
  needSquashfs = squashfsContents != [];
  makeSquashfsDrv = callPackage ./make-squashfs.nix {
    storeContents = squashfsContents;
    comp = squashfsCompression;
  };
in
  stdenv.mkDerivation {
    name = isoName;
    __structuredAttrs = true;

    buildCommandPath = ./make-iso9660-image.sh;
    nativeBuildInputs =
      [
        xorriso
        syslinux
        zstd
        libossp_uuid
      ]
      ++ lib.optionals needSquashfs makeSquashfsDrv.nativeBuildInputs;

    inherit
      isoName
      bootable
      bootImage
      compressImage
      volumeID
      efiBootImage
      efiBootable
      isohybridMbrImage
      usbBootable
      ;

    sources = map (x: x.source) contents;
    targets = map (x: x.target) contents;

    objects = map (x: x.object) storeContents;
    symlinks = map (x: x.symlink) storeContents;

    squashfsCommand = lib.optionalString needSquashfs makeSquashfsDrv.buildCommand;

    closureInfo = closureInfo {rootPaths = map (x: x.object) storeContents;};
  }
