{
  config,
  lib,
  pkgs,
  ...
}: let
  inInitrd = config.boot.initrd.supportedFilesystems.btrfs or false;
in {
  config = lib.mkIf (inInitrd && !config.boot.initrd.systemd.enable) {
    boot.initrd.extraUtilsCommands = ''
      copy_bin_and_libs ${pkgs.btrfs-progs}/bin/btrfs
      ln -sv btrfs $out/bin/btrfsck
      ln -sv btrfsck $out/bin/fsck.btrfs
    '';

    boot.initrd.extraUtilsCommandsTest = ''
      $out/bin/btrfs --version
    '';

    boot.initrd.postDeviceCommands = ''
      btrfs device scan
    '';
  };
}
