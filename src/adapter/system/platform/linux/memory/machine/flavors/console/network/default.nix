{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network {
  connection = ./connection;
  names = ./names;
  remote = ./remote;
}
