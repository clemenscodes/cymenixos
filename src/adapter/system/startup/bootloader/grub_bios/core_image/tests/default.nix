_:
let
  inherit (builtins) match;
  core_image =
    format:
    import ../. {
      grub2 = "/grub2";
      stdenvNoCC.mkDerivation = attributes: attributes;
      writeText = name: text: {
        outPath = "/${name}";
        inherit text;
      };
      menu_search_path = "/grub/grub.cfg";
      inherit format;
    };
  disk_image = core_image "i386-pc";
  disc_image = core_image "i386-pc-eltorito";
  presence = pattern: text: match pattern text != null;
in
[
  {
    name = "the core image is named for its format and built by grub-mkimage";
    outcome = {
      inherit (disk_image) name nativeBuildInputs;
      disc_name = disc_image.name;
    };
    expectation = {
      name = "grub-bios-core-i386-pc.img";
      nativeBuildInputs = [ "/grub2" ];
      disc_name = "grub-bios-core-i386-pc-eltorito.img";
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
    name = "the core image reads GPT, ext4, btrfs and ISO 9660 and starts Linux";
    outcome = presence ".* biosdisk part_gpt ext2 btrfs iso9660 .* linux .*" disk_image.buildPhase;
    expectation = true;
  }
]
