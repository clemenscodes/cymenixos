{ cymenixos }:
let
  inherit (cymenixos.packages) jq runCommand;
in
{ configuration, flavor }:
runCommand flavor {
  nativeBuildInputs = [ jq ];
  inherit configuration;
} (builtins.readFile ./flavor_tree.sh)
