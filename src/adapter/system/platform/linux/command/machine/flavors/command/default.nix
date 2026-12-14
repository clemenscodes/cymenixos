{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  base = ./base;
  security = ./security;
  startup = ./startup;
}
