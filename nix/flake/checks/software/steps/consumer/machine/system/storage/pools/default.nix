{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.pools {
  system = ./system;
}
