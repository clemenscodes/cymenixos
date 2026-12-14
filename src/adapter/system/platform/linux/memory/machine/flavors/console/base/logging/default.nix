{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.base.logging {
  adapter = "svlogd";
}
