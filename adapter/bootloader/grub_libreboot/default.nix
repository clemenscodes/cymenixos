{core, ...}: let
  inherit (core.module_system) adapter;
in
  adapter {
    port = core.startup.ports.bootloader;
    name = "grub_libreboot";
    implementation = {settings, ...}: {
      interface = {
        menu_path = "/boot/grub/grub.cfg";
        menu_header = "set timeout=${toString settings.menu_timeout}\n";
        inherit (settings) boot_directory boot_mount_point;
        entry_template = ''
          menuentry "@title@" {
            set gfxpayload=keep
            linux @kernel@ @parameters@
            initrd @initramfs@
          }
        '';
      };
    };
  }
