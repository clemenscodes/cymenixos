{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.applications.keys {
  agent = ./agent;
  card = ./card;
}
