{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports {
  flavors = ./flavors;
  preferences = ./preferences;
  system = ./system;
}
