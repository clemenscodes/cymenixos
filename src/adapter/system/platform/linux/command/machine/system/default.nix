{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system {
  platform = ./platform;
  users = ./users;
}
