{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.network.remote.shell {
  adapter = "dropbear";
  adapters.dropbear.remote_forwarding = true;
  host_key.file = "/etc/ssh/ssh_host_ed25519_key";
}
