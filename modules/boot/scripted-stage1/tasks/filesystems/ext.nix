{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf (!config.boot.initrd.systemd.enable) {
    system.fsPackages = [pkgs.e2fsprogs];

    boot.initrd.availableKernelModules = [
      "ext2"
      "ext4"
    ];

    boot.initrd.extraUtilsCommands = ''
      copy_bin_and_libs ${pkgs.e2fsprogs}/sbin/e2fsck
      copy_bin_and_libs ${pkgs.e2fsprogs}/sbin/tune2fs
      ln -sv e2fsck $out/bin/fsck.ext2
      ln -sv e2fsck $out/bin/fsck.ext3
      ln -sv e2fsck $out/bin/fsck.ext4
    '';
  };
}
