{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base {
  logging = ./logging;
  name_service = ./name_service;
  userland = ./userland;
}
