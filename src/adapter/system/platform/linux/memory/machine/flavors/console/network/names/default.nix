{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network.names {
  discovery = ./discovery;
}
