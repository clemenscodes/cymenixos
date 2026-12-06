{ cymenixos }:
cymenixos.lib.x86_64-linux.ports.flavors.startup {
  init = ./init;
  initramfs = ./initramfs;
  kernel = ./kernel;
}
