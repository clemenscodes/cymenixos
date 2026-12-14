{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.platform {
  adapter = "linux";
}
