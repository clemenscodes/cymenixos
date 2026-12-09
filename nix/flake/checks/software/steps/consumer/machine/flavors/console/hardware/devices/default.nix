{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.hardware.devices {
  adapter = "eudev";
}
