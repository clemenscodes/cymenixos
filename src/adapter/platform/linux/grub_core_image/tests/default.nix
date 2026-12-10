_:
let
  inherit (builtins) match;
  core_image =
    format: platform_modules:
    import ../. {
      grub = "/grub2";
      stdenvNoCC.mkDerivation = attributes: attributes;
      writeText = name: text: {
        outPath = "/${name}";
        inherit text;
      };
      menu_search_path = "/grub/grub.cfg";
      inherit format platform_modules;
    };
  disk_image = core_image "i386-pc" [ "biosdisk" ];
  disc_image = core_image "i386-pc-eltorito" [ "biosdisk" ];
  system_image = core_image "x86_64-efi" [ ];
  presence = pattern: text: match pattern text != null;
  module_pattern =
    ".* biosdisk part_gpt part_msdos lvm ext2 btrfs zfs fat squash4 iso9660 "
    + ".* linux .*";
in
[
  {
    name = "the core image is named for its format and built by grub-mkimage";
    outcome = {
      inherit (disk_image) name nativeBuildInputs;
      disc_name = disc_image.name;
      system_name = system_image.name;
    };
    expectation = {
      name = "grub-core-i386-pc.img";
      nativeBuildInputs = [ "/grub2" ];
      disc_name = "grub-core-i386-pc-eltorito.img";
      system_name = "grub-core-x86_64-efi.img";
    };
  }
  {
    name = "the core image embeds the configuration that finds the menu";
    outcome = presence (
      ".*grub-mkimage --format=i386-pc --output=[$]out "
      + "--config=/embedded.cfg --prefix=/boot/grub .*"
    ) disk_image.buildPhase;
    expectation = true;
  }
  {
    name =
      "the core image reads GPT, MBR, LVM, ext4, btrfs, ZFS, FAT and ISO 9660 "
      + "and starts Linux";
    outcome = presence module_pattern disk_image.buildPhase;
    expectation = true;
  }
  {
    name = "the core image of UEFI leaves out the disk access of the BIOS";
    outcome = presence ".*biosdisk.*" system_image.buildPhase;
    expectation = false;
  }
]
