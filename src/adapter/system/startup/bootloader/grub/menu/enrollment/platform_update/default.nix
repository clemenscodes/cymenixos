{
  callPackage,
  lib,
  stdenvNoCC,
  platform_list,
  platform_key,
  update_file,
}:
let
  inherit (lib) getExe;
  verification = callPackage ./verification { };
in
stdenvNoCC.mkDerivation {
  name = "platform-key.auth";
  buildCommand = ''
    ${getExe verification} ${platform_list} ${platform_key} ${update_file}
    cp ${update_file} "$out"
  '';
}
