{ cymenixos, ... }:
let
  inherit (builtins) baseNameOf match;
  inherit (cymenixos.tree.nodes."system/startup/bootloader".adapters) limine;
  outcome =
    start: mount_point:
    limine.implementation {
      node = {
        files = {
          directory = "${mount_point}/cymenixos";
          inherit mount_point;
        };
        menu.timeout = 0;
      };
      settings = { };
      contributions = [ ];
      dependencies.firmware = { inherit start; };
    };
  efi_outcome = outcome "efi_application" "/boot";
  inherit (efi_outcome.interface) installation menu;
in
[
  {
    name = "limine starts from a BIOS and from UEFI";
    outcome = map (start: (outcome start "/boot").errors or [ ]) [
      "boot_sector"
      "efi_application"
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "a firmware that reads a menu of GRUB is an error";
    outcome = map cymenixos.error.description (outcome "grub_configuration" "/boot")
    .errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the boot_sector or an efi_application, "
        + "found a firmware that starts the grub_configuration"
      )
    ];
  }
  {
    name = "limine reads FAT alone and keeps its menu below the mount point of the boot files";
    outcome = {
      inherit (efi_outcome.interface) formats;
      inherit (menu) path header;
    };
    expectation = {
      formats = [ "vfat" ];
      path = "/boot/limine/limine.conf";
      header = "timeout: 0\n";
    };
  }
  {
    name = "an entry of limine starts Linux from the partition of its menu";
    outcome = menu.entry_template;
    expectation = ''
      /@title@
          protocol: linux
          path: boot():@kernel@
          cmdline: @parameters@
          module_path: boot():@initramfs@
    '';
  }
  {
    name = "limine fills the BIOS boot partition, the EFI system partition and the boot files";
    outcome = {
      disk = baseNameOf installation.disk;
      efi_system = match ".*-limine-trees/efi_system" installation.efi_system;
      boot_tree = match ".*-limine-trees/boot" installation.boot_tree;
      inherit (installation) optical_disc;
    };
    expectation = {
      disk = "limine-bios-installation";
      efi_system = [ ];
      boot_tree = [ ];
      optical_disc = null;
    };
  }
]
