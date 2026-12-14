{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network.connection {
  adapter = "udhcpc";
}
