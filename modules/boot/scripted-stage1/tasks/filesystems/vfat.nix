{
  config,
  lib,
  pkgs,
  ...
}: let
  inInitrd = config.boot.initrd.supportedFilesystems.vfat or false;
in {
  config = lib.mkIf ((config.boot.supportedFilesystems.vfat or false) && inInitrd && !config.boot.initrd.systemd.enable) {
    boot.initrd.extraUtilsCommands = ''
      copy_bin_and_libs ${pkgs.dosfstools}/sbin/dosfsck
      ln -sv dosfsck $out/bin/fsck.vfat
    '';
  };
}
