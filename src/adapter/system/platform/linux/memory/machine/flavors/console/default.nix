{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  applications = ./applications;
  base = ./base;
  hardware = ./hardware;
  identity = ./identity;
  network = ./network;
  package_store = ./package_store;
  security = ./security;
  services = ./services;
  startup = ./startup;
}
