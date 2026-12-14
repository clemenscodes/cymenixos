{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.authorization {
  adapter = "polkit";
}
