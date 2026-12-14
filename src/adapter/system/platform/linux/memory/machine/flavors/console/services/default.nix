{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.services {
  message_bus = ./message_bus;
  programs = ./programs;
}
