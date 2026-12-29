{
  callPackage,
  grub2_efi,
}: let
  adapters = ../../../src/adapter/system;
  grub = grub2_efi.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [(adapters + "/platform/linux/packages/foreign_code/grub-bootnext.patch") (adapters + "/platform/linux/packages/foreign_code/grub-start-list.patch")];
  });
in
  callPackage (adapters + "/startup/bootloader/grub/core_image") {
    inherit grub;
    menu_search_path = "/grub/grub.cfg";
    format = "x86_64-efi";
    platform_modules = ["efifwsetup" "bootnext" "efi_gop" "efi_uga" "chain" "true" "gettext" "halt" "ls" "cat" "password_pbkdf2"];
    firmware_verification = true;
    start_list = true;
  }
