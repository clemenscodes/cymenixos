{ cymenixos, ... }:
cymenixos.family {
  ext4 = import ./ext4 { inherit cymenixos; };
  btrfs = import ./btrfs { inherit cymenixos; };
  vfat = import ./vfat { inherit cymenixos; };
  zfs = import ./zfs { inherit cymenixos; };
}
