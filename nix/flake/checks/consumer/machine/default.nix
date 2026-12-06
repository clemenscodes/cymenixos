{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports {
  flavors = ./flavors;
  system = ./system;
}
