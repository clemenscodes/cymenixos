{ cymenixos, ... }:
cymenixos.settings.flavors.startup {
  init = ./init;
  initramfs = ./initramfs;
  kernel = ./kernel;
}
