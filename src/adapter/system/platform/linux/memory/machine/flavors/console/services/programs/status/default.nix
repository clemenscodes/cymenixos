{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.services.programs {
  adapter = "shell";
  output = "console";
}
