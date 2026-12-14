{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.package_store {
  adapter = "nix";
}
