{ pool, partition }:
let
  inherit (builtins) hashString substring;
  digest = hashString "sha256" "cymenixos partition ${pool} ${partition}";
  part = start: length: substring start length digest;
in
"${part 0 8}-${part 8 4}-4${part 13 3}-8${part 17 3}-${part 20 12}"
