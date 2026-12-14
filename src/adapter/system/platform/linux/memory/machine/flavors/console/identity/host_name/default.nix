{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.identity.host_name {
  adapter = "linux";
  name = "cymenixos-memory";
}
