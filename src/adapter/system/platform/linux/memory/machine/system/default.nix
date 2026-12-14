{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system {
  platform = ./platform;
  hardware = ./hardware;
  startup = ./startup;
  storage = ./storage;
  users = ./users;
}
