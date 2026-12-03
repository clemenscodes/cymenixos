{ cymenixos, ... }:
cymenixos.settings.system.startup.bootloader {
  adapter = "grub_libreboot";
  menu.timeout = 0;
}
