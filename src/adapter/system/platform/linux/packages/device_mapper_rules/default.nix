{
  stdenvNoCC,
  device_mapper,
  rule_names,
}:
let
  inherit (builtins) concatStringsSep;
  rule_link =
    rule_name:
    "ln --symbolic ${device_mapper.out}/lib/udev/rules.d/${rule_name} \"$rule_directory\"";
in
stdenvNoCC.mkDerivation {
  name = "device-mapper-rules";
  buildCommand = ''
    rule_directory="$out/lib/udev/rules.d"
    mkdir --parents "$rule_directory"
    ${concatStringsSep "\n" (map rule_link rule_names)}
  '';
}
