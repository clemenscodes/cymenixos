{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.virtualization {
  hardware = ./hardware;
}
