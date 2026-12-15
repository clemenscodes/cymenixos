{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network.names.discovery {
  adapter = "avahi";
  publications = [ "addresses" ];
}
