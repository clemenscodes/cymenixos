{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.shares {
  adapter = "erofs";
  mount_point = "/nix/store";
  tag = "store";
}
