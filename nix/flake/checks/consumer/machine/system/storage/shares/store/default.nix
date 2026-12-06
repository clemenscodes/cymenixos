{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.shares {
  adapter = "nine_p";
  mount_point = "/nix/store";
  tag = "store";
}
