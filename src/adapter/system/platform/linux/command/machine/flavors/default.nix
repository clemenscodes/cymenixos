{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  default_flavor = "command";
  command = ./command;
}
