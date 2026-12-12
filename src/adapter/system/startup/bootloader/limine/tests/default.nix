{ cymenixos, ... }:
let
  inherit (builtins) baseNameOf match;
  inherit (cymenixos.tree.nodes."system/startup/bootloader".adapters) limine;
  arguments = start: mount_point: {
    node = {
      files = {
        directory = "${mount_point}/cymenixos";
        inherit mount_point;
      };
      menu.timeout = 0;
    };
    settings = {
      efi_system = {
        pool = "system";
        partition = "boot";
      };
      bios_boot = {
        pool = "system";
        partition = "bios_boot";
      };
    };
    contributions = [
      {
        file_systems = [
          {
            inherit mount_point;
            root = "";
            mount_plan = "start";
            firmware_drivers = [ ];
            entries = {
              pool = "system";
              partition = "boot";
            };
          }
        ];
      }
    ];
    dependencies.firmware = { inherit start; };
  };
  outcome =
    start: mount_point: limine.implementation (arguments start mount_point);
  efi_arguments = arguments "efi_application" "/boot";
  efi_outcome = outcome "efi_application" "/boot";
  measured_outcome = limine.implementation {
    inherit (efi_arguments) node settings dependencies;
    contributions = efi_arguments.contributions ++ [
      { measured_programs = [ "/sealing" ]; }
    ];
  };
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
    name =
      "a program that seals to the measurements of the start is an error, since limine predicts"
      + " none and nothing would be sealed";
    outcome = map (stated_error: stated_error.path) measured_outcome.errors;
    expectation = [ [ "measured_programs" ] ];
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
    name =
      "limine fills the BIOS boot partition and the EFI system partition it names and the boot"
      + " files";
    outcome = {
      disk = baseNameOf installation.disk.tool;
      disk_partition = installation.disk.partition;
      efi_system = match ".*-limine-trees/efi_system" installation.efi_system.tree;
      inherit (installation.efi_system) mount_point;
      boot_tree = match ".*-limine-trees/boot" installation.boot_tree;
      inherit (installation) optical_disc;
    };
    expectation = {
      disk = "limine-bios-installation";
      disk_partition = "bios_boot";
      efi_system = [ ];
      mount_point = "/boot";
      boot_tree = [ ];
      optical_disc = null;
    };
  }
]
