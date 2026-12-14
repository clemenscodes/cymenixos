{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.security.authentication {
  stack = ./stack;
}
