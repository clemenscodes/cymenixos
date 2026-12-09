{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system {
  hardware = ./hardware;
  startup = ./startup;
  storage = ./storage;
  users = ./users;
}
