{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.preferences.applications {
  keys = ./keys;
}
