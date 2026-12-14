{ cymenixos, core_image_source }:
{
  menu_search_path,
  menu_search_hint ? null,
  menu_search_identity ? null,
  public_keys ? [ ],
  signature ? null,
}:
let
  inherit (cymenixos) packages;
  inherit (packages) callPackage grub2 grub2_efi;
  boot_image = "${grub2}/lib/grub/i386-pc/boot.img";
  bios_modules = [ "biosdisk" ];
  core_image = callPackage core_image_source {
    inherit menu_search_path menu_search_hint menu_search_identity;
    format = "i386-pc";
    grub = grub2;
    platform_modules = bios_modules;
  };
  optical_disc_image = callPackage core_image_source {
    inherit menu_search_path menu_search_hint menu_search_identity;
    format = "i386-pc-eltorito";
    grub = grub2;
    platform_modules = bios_modules;
  };
  system_image = callPackage core_image_source {
    inherit
      menu_search_path
      menu_search_hint
      menu_search_identity
      public_keys
      ;
    format = "x86_64-efi";
    grub = grub2_efi;
    platform_modules = [
      "efifwsetup"
      "bootnext"
    ];
    firmware_verification = signature != null;
  };
  boot_sector = callPackage ./boot_sector { inherit boot_image core_image; };
  system_tree = callPackage ./system_tree {
    core_image = system_image;
    inherit signature;
  };
in
{
  disk = "${boot_sector}/bin/grub-bios-installation";
  optical_disc = "${optical_disc_image}";
  efi_system = "${system_tree}";
  boot_tree = null;
}
