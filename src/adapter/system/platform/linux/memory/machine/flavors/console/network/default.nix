{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network {
  connection = ./connection;
  remote = ./remote;
}
