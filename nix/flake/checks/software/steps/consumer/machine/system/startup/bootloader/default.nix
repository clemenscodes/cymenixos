{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.startup.bootloader {
  adapter = "grub_libreboot";
  menu.timeout = 0;
}
