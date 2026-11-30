{
  core,
  ports,
  packages,
}:
{
  ext4 = import ./ext4 { inherit core ports packages; };
  btrfs = import ./btrfs { inherit core ports packages; };
}
