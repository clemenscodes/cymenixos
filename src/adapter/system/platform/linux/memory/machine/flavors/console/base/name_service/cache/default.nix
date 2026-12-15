{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base.name_service.cache {
  adapter = "nsncd";
}
