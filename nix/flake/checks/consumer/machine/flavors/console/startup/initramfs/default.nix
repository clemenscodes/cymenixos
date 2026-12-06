{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup.initramfs {
  adapter = "cpio";
}
