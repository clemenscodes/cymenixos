{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  default_flavor = "console";
  console = ./console;
}
