{
  callPackage,
  path,
}:
callPackage (path + "/pkgs/os-specific/linux/zfs/generic.nix") {configFile = "user";} {
  version = "2.4.5";
  hash = "sha256-rKMz08ypffHFvbgcCWW8SYW+xotu65tZ6g1fai4XFu0=";
  kernelModuleAttribute = "zfs_2_4";
  kernelMinSupportedMajorMinor = "4.18";
  kernelMaxSupportedMajorMinor = "7.3";
  tests = {};
}
