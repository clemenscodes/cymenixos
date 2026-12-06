{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup.kernel {
  adapter = "linux";
  parameters = [
    "quiet"
  ];
}
