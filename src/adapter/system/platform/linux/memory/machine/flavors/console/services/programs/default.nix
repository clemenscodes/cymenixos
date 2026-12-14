{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.services.programs {
  status = ./status;
}
