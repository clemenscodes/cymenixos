{ cymenixos }:
{
  ext4 = import ./ext4 { inherit cymenixos; };
  btrfs = import ./btrfs { inherit cymenixos; };
  vfat = import ./vfat { inherit cymenixos; };
}
