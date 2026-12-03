{ cymenixos, ... }:
cymenixos.settings.flavors.startup.kernel {
  adapter = "linux";
  parameters = [
    "quiet"
  ];
}
