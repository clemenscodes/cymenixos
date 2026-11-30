{
  eudev,
  linkFarm,
  stdenvNoCC,
  sources,
}:
let
  inherit (builtins)
    concatStringsSep
    stringLength
    storeDir
    substring
    unsafeDiscardStringContext
    ;
  inherit (sources) files derivations;
  hash_prefix_length = 33;
  store_root = rule_file: dirOf rule_file == storeDir;
  bare_name =
    file_name: substring hash_prefix_length (stringLength file_name) file_name;
  rule_name =
    rule_file:
    let
      file_name = unsafeDiscardStringContext (baseNameOf rule_file);
    in
    if store_root rule_file then bare_name file_name else file_name;
  rule_link = rule_file: {
    name = rule_name rule_file;
    path = rule_file;
  };
  contributed_rules = linkFarm "udev-contributed-rules" (map rule_link files);
  package_rules = rule_package: "${rule_package}/lib/udev/rules.d";
  rule_directories = [
    "${eudev}/var/lib/udev/rules.d"
    "${eudev}/etc/udev/rules.d"
  ]
  ++ map package_rules derivations
  ++ [ "${contributed_rules}" ];
in
stdenvNoCC.mkDerivation {
  name = "udev-rules";
  dontUnpack = true;
  buildPhase = ''
    mkdir --parents "$out"
    for directory in ${concatStringsSep " " rule_directories}; do
      if [ -d "$directory" ]; then
        for rule in "$directory"/*; do
          if [ -e "$rule" ]; then
            ln --symbolic --force "$rule" "$out/"
          fi
        done
      fi
    done
  '';
  dontInstall = true;
}
