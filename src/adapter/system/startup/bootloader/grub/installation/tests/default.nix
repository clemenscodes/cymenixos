{ cymenixos, ... }:
let
  inherit (builtins) baseNameOf match;
  installation =
    cymenixos.tree.families."system/startup/bootloader/grub".installation
      {
        menu_search_path = "/boot/grub/grub.cfg";
      };
in
[
  {
    name = "the installation of GRUB fills both boot partitions and an optical disc";
    outcome = {
      disk = baseNameOf installation.disk;
      optical_disc = match ".*-grub-core-i386-pc-eltorito[.]img" installation.optical_disc;
      efi_system = match ".*-grub-efi-system-tree" installation.efi_system;
      inherit (installation) boot_tree;
    };
    expectation = {
      disk = "grub-bios-installation";
      optical_disc = [ ];
      efi_system = [ ];
      boot_tree = null;
    };
  }
]
