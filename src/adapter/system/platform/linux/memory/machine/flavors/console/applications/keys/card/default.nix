{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.applications.keys.card {
  adapter = [ "p11_kit" ];
  adapters.p11_kit.server_scope = "machine";
}
