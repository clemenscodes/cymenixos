{
  closureInfo,
  e2fsprogs,
  lib,
  stdenvNoCC,
}: {
  generation,
  bootloader,
  label,
  size,
}: let
  boot_directory = "/boot/${baseNameOf generation.path}";
  entry = lib.replaceStrings ["@title@" "@kernel@" "@initramfs@" "@parameters@"] ["cymenixos" "${boot_directory}/kernel" "${boot_directory}/initramfs" (builtins.concatStringsSep " " generation.parameters)] bootloader.entry_template;
  menu = bootloader.menu_header + entry;
  closure = closureInfo {rootPaths = [generation.path];};
in
  stdenvNoCC.mkDerivation {
    name = "disk.raw";
    dontUnpack = true;
    nativeBuildInputs = [e2fsprogs];
    inherit menu;
    passAsFile = ["menu"];
    buildPhase = ''
      root="$PWD/root"
      mkdir -p "$root/nix/store" "$root${boot_directory}" "$root$(dirname ${bootloader.menu_path})" "$root/proc" "$root/sys" "$root/dev" "$root/run" "$root/tmp" "$root/etc"
      while read -r store_path; do
        cp -a "$store_path" "$root/nix/store/"
      done < ${closure}/store-paths
      cp ${generation.kernel} "$root${boot_directory}/kernel"
      cp ${generation.initramfs} "$root${boot_directory}/initramfs"
      cp "$menuPath" "$root${bootloader.menu_path}"
      mke2fs -q -t ext4 -d "$root" -L ${label} disk.raw ${size}
    '';
    installPhase = ''
      cp disk.raw "$out"
    '';
  }
