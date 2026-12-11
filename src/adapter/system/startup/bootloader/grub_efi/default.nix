{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
    linux
    ports
    structure
    type
    ;
  inherit (cymenixos.packages.lib) optional;
  menu = linux.grub_menu { inherit cymenixos; };
  grub_installation = linux.grub_installation { inherit cymenixos; };
  start_error =
    start:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a firmware that starts the efi_application, as UEFI";
      finding = "a firmware that starts the ${start}";
    };
in
adapter {
  port = ports.system.startup.bootloader;
  name = "grub_efi";
  receivers = [ ports.flavors.base.hierarchy ];
  dependencies = {
    firmware = type.adapter ports.system.hardware.firmware.platform;
    signature = type.option (type.adapter ports.system.startup.signature);
  };
  settings = structure "grub_efi" (
    menu.settings_fields
    // {
      firmware = structure.field menu.firmware_settings { default = { }; };
    }
  );
  implementation =
    {
      node,
      settings,
      contributions,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.firmware) start;
      errors = optional (start != "efi_application") (start_error start);
      startup_signature = dependencies.signature or null;
      menu_outcome = menu.outcome {
        inherit node settings contributions;
        efi_loader = "${installation.efi_system}/EFI/BOOT/BOOTX64.EFI";
        firmware_setup = true;
        inherit (settings.firmware) confirmed_drivers;
        efi_signer =
          if startup_signature == null then null else startup_signature.signer;
        efi_certificates =
          if startup_signature == null then [ ] else startup_signature.certificates;
        efi_system_directory =
          cymenixos.storage.firmware_partitions.efi_system.file_system.mount_point;
        efi_enrollment = startup_signature;
      };
      menu_signature = settings.signature or null;
      installation = grub_installation {
        inherit (menu_outcome) menu_search_path;
        public_keys =
          if menu_signature == null then [ ] else menu_signature.public_keys;
        signature = startup_signature;
      };
      outcome = {
        interface = menu_outcome.interface // {
          inherit installation;
        };
        inherit (menu_outcome) contributions;
      };
    in
    if errors ++ menu_outcome.errors == [ ] then
      outcome
    else
      {
        inherit (outcome) interface;
        errors = errors ++ menu_outcome.errors;
      };
}
