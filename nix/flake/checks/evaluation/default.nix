{
  callPackage,
  directories,
  stdenvNoCC,
}:
let
  inherit (builtins) concatStringsSep length;
  directory_check =
    stated: callPackage ./directory { inherit (stated) directory cases; };
  directory_checks = map directory_check directories;
  directory_count = toString (length directories);
in
stdenvNoCC.mkDerivation {
  name = "evaluation";
  dontUnpack = true;
  checks = concatStringsSep " " directory_checks;
  buildPhase = ''
    echo "evaluation: ${directory_count} directories passed"
  '';
  installPhase = ''
    touch "$out"
  '';
}
