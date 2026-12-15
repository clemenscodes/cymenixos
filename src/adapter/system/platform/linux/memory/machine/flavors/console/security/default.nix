{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security {
  authentication = ./authentication;
  authorization = ./authorization;
  secrets = ./secrets;
  tokens = ./tokens;
}
