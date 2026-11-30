{
  font-alias,
  gzip,
  lib,
  mkfontscale,
  stdenvNoCC,
  font_packages,
}:
let
  quoted_package = font_package: "\"${font_package}\"";
  package_words = lib.concatMapStringsSep " " quoted_package font_packages;
  font_pattern = ''.*\.\(ttf\|ttc\|otb\|otf\|pcf\|pfa\|pfb\|bdf\)\(\.gz\)?'';
in
stdenvNoCC.mkDerivation {
  name = "X11-fonts";
  nativeBuildInputs = [
    gzip
    mkfontscale
  ];
  font_alias = font-alias;
  preferLocalBuild = true;
  buildCommand = ''
    font_directory="$out/share/X11/fonts"
    mkdir --parents "$font_directory"
    for font_package in ${package_words}; do
      find "$font_package" -regex '${font_pattern}' \
        -exec ln --symbolic --force --target-directory="$font_directory" \
        '{}' ';'
    done
    cd "$font_directory"
    for compressed_font in *.gz; do
      if [ -e "$compressed_font" ]; then
        gunzip --force "$compressed_font"
      fi
    done
    mkfontscale
    mkfontdir
    find "$font_alias/" -name fonts.alias -exec cat '{}' '+' > fonts.alias
  '';
}
