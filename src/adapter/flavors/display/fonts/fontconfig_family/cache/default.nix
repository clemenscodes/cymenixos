{
  fontconfig,
  stdenvNoCC,
  font_packages,
}:
let
  inherit (builtins) concatStringsSep;
  directory_line = package: "<dir>${package}/share/fonts</dir>";
  directory_lines = concatStringsSep "\n" (map directory_line font_packages);
in
stdenvNoCC.mkDerivation {
  name = "fontconfig-cache";
  dontUnpack = true;
  nativeBuildInputs = [ fontconfig ];
  buildPhase = ''
    cat > fonts.conf <<CONFIGURATION
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
    ${directory_lines}
    <cachedir>$out</cachedir>
    </fontconfig>
    CONFIGURATION
    mkdir --parents "$out"
    HOME="$TMPDIR" FONTCONFIG_FILE="$PWD/fonts.conf" fc-cache --system-only
  '';
  dontInstall = true;
}
