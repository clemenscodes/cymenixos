{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network.remote {
  shell = ./shell;
}
