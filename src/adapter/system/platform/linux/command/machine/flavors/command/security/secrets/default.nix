{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.secrets {
  adapter = [ "age" ];
}
