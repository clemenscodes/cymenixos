{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security {
  tokens = ./tokens;
  secrets = ./secrets;
}
