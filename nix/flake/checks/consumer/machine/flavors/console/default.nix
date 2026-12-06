{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  banner = ./banner;
  base = ./base;
  hardware = ./hardware;
  identity = ./identity;
  session = ./session;
  startup = ./startup;
  virtualization = ./virtualization;
}
