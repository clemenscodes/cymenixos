{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.preferences {
  applications = ./applications;
}
