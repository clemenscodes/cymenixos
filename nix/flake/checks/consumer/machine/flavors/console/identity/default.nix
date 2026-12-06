{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.identity {
  host_name = ./host_name;
}
