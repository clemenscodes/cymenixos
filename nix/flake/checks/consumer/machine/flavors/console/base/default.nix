{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base {
  hierarchy = ./hierarchy;
  logging = ./logging;
  userland = ./userland;
}
