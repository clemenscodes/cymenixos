{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.applications {
  keys = ./keys;
}
