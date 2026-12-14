{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup.init {
  adapter = "shell";
}
