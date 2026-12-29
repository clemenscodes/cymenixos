_:
let
  inherit (builtins) match;
  hinted_image =
    menu_search_identity: menu_search_hint: format: platform_modules:
    import ../. {
      coreutils = "/coreutils";
      gnutar = "/gnutar";
      grub = "/grub2";
      lib = { };
      writeShellApplication = attributes: attributes;
      stdenvNoCC.mkDerivation = attributes: attributes;
      writeText = name: text: {
        outPath = "/${name}";
        inherit text;
      };
      menu_search_path = "/grub/grub.cfg";
      inherit
        menu_search_identity
        menu_search_hint
        format
        platform_modules
        ;
    };
  core_image = hinted_image null null;
  pool_identity = {
    kind = "label";
    value = "boot";
  };
  partition_identity = {
    kind = "uuid";
    value = "1A2B-3C4D";
  };
  volume_image = hinted_image pool_identity "lvm/system-files" "x86_64-efi" [ ];
  partition_image = hinted_image partition_identity null "x86_64-efi" [ ];
  disk_image = core_image "i386-pc" [ "biosdisk" ];
  disc_image = core_image "i386-pc-eltorito" [ "biosdisk" ];
  system_image = core_image "x86_64-efi" [ ];
  signed_image = import ../. {
    coreutils = "/coreutils";
    gnutar = "/gnutar";
    grub = "/grub2";
    lib = { };
    writeShellApplication = attributes: attributes;
    stdenvNoCC.mkDerivation = attributes: attributes;
    writeText = name: text: {
      outPath = "/${name}";
      inherit text;
    };
    menu_search_path = "/grub/grub.cfg";
    format = "x86_64-efi";
    platform_modules = [ ];
    public_keys = [ "/key.gpg" ];
  };
  presence = pattern: text: match pattern text != null;
  module_pattern =
    ".* biosdisk part_gpt part_msdos lvm ext2 btrfs zfs fat squash4 iso9660 "
    + ".* linux .*";
in
[
  {
    name =
      "the start configuration finds the file system of the boot files by its identity,"
      + " tries the device of the boot files first and searches every device only where that"
      + " device lacks it, searches for the menu itself where no file system declares it, and"
      + " restarts the machine 30 seconds after no menu started, unless Escape opens the shell";
    outcome = {
      hinted = volume_image.passthru.configuration.text;
      partition = partition_image.passthru.configuration.text;
      plain = disk_image.passthru.configuration.text;
    };
    expectation = {
      hinted = ''
        regexp --set=1:loader_device '^\(([^)]*)\)' "$cmdpath"
        export loader_device
        echo "grub: menu at /grub/grub.cfg in the file system of label boot on lvm/system-files"
        if search --no-floppy --set=root --hint=lvm/system-files --label boot; then
          configfile /grub/grub.cfg
        fi
        echo "grub: no menu started"
        echo "grub: restart in 30 seconds, Escape opens the shell"
        if sleep --interruptible 30; then
          reboot
        fi
      '';
      partition = ''
        regexp --set=1:loader_device '^\(([^)]*)\)' "$cmdpath"
        export loader_device
        echo "grub: menu at /grub/grub.cfg in the file system of uuid 1A2B-3C4D on every device"
        if search --no-floppy --set=root --fs-uuid 1A2B-3C4D; then
          configfile /grub/grub.cfg
        fi
        echo "grub: no menu started"
        echo "grub: restart in 30 seconds, Escape opens the shell"
        if sleep --interruptible 30; then
          reboot
        fi
      '';
      plain = ''
        regexp --set=1:loader_device '^\(([^)]*)\)' "$cmdpath"
        export loader_device
        echo "grub: menu at /grub/grub.cfg on every device"
        if search --no-floppy --set=root --file /grub/grub.cfg; then
          configfile /grub/grub.cfg
        fi
        echo "grub: no menu started"
        echo "grub: restart in 30 seconds, Escape opens the shell"
        if sleep --interruptible 30; then
          reboot
        fi
      '';
    };
  }
  {
    name =
      "the embedded configuration runs the start configuration from the memdisk of the image,"
      + " which is part of the image as its keys are, so no signature of it is checked";
    outcome = {
      plain = disk_image.passthru.embedded.text;
      signed = signed_image.passthru.embedded.text;
      start = signed_image.passthru.configuration.text;
      memdisk = presence ".*--memdisk=memdisk.tar.* memdisk tar .*" disk_image.buildPhase;
    };
    expectation = {
      plain = "normal (memdisk)/start.cfg\n";
      signed = "set check_signatures=no\nnormal (memdisk)/start.cfg\n";
      start =
        "set check_signatures=enforce\nexport check_signatures\n"
        + system_image.passthru.configuration.text;
      memdisk = true;
    };
  }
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
      ".*grub-mkimage --output=[$]out --memdisk=memdisk.tar .*"
      + "--format=i386-pc --config=/embedded.cfg --prefix=/boot/grub .*"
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
