{ cymenixos }:
cymenixos.lib.x86_64-linux.ports.flavors.startup.kernel {
  adapter = "linux";
  firmware_entry = true;
  parameters = [ "quiet" ];
}
