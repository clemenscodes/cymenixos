{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base {
  logging = ./logging;
  userland = ./userland;
}
