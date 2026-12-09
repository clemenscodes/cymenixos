{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.shares {
  store = ./store;
}
