{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base.userland {
  adapter = "gnu";
}
