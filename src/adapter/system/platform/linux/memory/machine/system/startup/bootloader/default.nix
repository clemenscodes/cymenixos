{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.startup.bootloader {
  adapter = "grub_bios";
  adapters.grub_bios.bios_boot = {
    pool = "system";
    partition = null;
  };
}
