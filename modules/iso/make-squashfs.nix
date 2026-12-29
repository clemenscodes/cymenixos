{
  lib,
  stdenv,
  squashfsTools,
  closureInfo,
  fileName ? "squashfs",
  storeContents ? [],
  pseudoFiles ? [],
  noStrip ? false,
  comp ? "xz -Xdict-size 100%",
  hydraBuildProduct ? false,
}: let
  pseudoFilesArgs = lib.concatMapStrings (f: ''-p "${f}" '') pseudoFiles;
  compFlag =
    if comp == null
    then "-no-compression"
    else "-comp ${comp}";
in
  stdenv.mkDerivation {
    name = "${fileName}${lib.optionalString (!hydraBuildProduct) ".img"}";
    __structuredAttrs = true;

    nativeBuildInputs = [squashfsTools];

    buildCommand =
      ''
        closureInfo=${closureInfo {rootPaths = storeContents;}}

        cp $closureInfo/registration nix-path-registration

        imgPath="$out"
      ''
      + lib.optionalString hydraBuildProduct ''

        mkdir $out
        imgPath="$out/${fileName}.squashfs"
      ''
      + lib.optionalString stdenv.buildPlatform.is32bit ''

        if ((NIX_BUILD_CORES > 48)); then
          NIX_BUILD_CORES=48
        fi
      ''
      + ''
        mksquashfs nix-path-registration $imgPath ${pseudoFilesArgs} \
          -no-hardlinks ${lib.optionalString noStrip "-no-strip"} -keep-as-directory -all-root -b 1048576 ${compFlag} \
          -processors $NIX_BUILD_CORES -root-mode 0755 -info -progress

        chunks=$(mktemp)

        split -l 1000 "$closureInfo/store-paths" "$chunks-"

        for chunk in $chunks-*; do
          mksquashfs $(cat "$chunk") "$imgPath" -no-hardlinks \
            ${lib.optionalString noStrip "-no-strip"} -keep-as-directory -all-root \
            -processors $NIX_BUILD_CORES -root-mode 0755 -no-recovery
        done
      ''
      + lib.optionalString hydraBuildProduct ''

        mkdir -p $out/nix-support
        echo "file squashfs-image $out/${fileName}.squashfs" >> $out/nix-support/hydra-build-products
      '';
  }
