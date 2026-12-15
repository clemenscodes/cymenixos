{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.applications.keys.agent {
  adapter = [ "gnupg" ];
}
