{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup {
  init = ./init;
  initramfs = ./initramfs;
  kernel = ./kernel;
}
