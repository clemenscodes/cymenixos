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
  extra_paths ? [],
}: let
  generation_name = baseNameOf generation.path;
  boot_directory = "${bootloader.boot_directory}/${generation_name}";
  mount_point = lib.removeSuffix "/" bootloader.boot_mount_point;
  menu_path_of = system_path: let
    relative_path = lib.removePrefix mount_point system_path;
  in
    if lib.hasPrefix "/" relative_path
    then relative_path
    else "/${relative_path}";
  entry = lib.replaceStrings ["@title@" "@kernel@" "@initramfs@" "@parameters@"] ["cymenixos 1" (menu_path_of "${boot_directory}/kernel") (menu_path_of "${boot_directory}/initramfs") (builtins.concatStringsSep " " generation.parameters)] bootloader.entry_template;
  menu = bootloader.menu_header + entry;
  closure = closureInfo {rootPaths = [generation.path] ++ extra_paths;};
in
  stdenvNoCC.mkDerivation {
    name = "disk.raw";
    dontUnpack = true;
    nativeBuildInputs = [e2fsprogs];
    inherit menu;
    passAsFile = ["menu"];
    buildPhase = ''
      root="$PWD/root"
      profile="$root/nix/var/nix/profiles/cymenixos"
      mkdir -p "$root/nix/store" "$root${boot_directory}" "$root$(dirname ${bootloader.menu_path})" "$profile" "$root/proc" "$root/sys" "$root/dev" "$root/run" "$root/tmp" "$root/etc" "$root/var"
      while read -r store_path; do
        cp -a "$store_path" "$root/nix/store/"
      done < ${closure}/store-paths
      cp ${generation.kernel} "$root${boot_directory}/kernel"
      cp ${generation.initramfs} "$root${boot_directory}/initramfs"
      cp "$menuPath" "$root${bootloader.menu_path}"
      ln -s ${generation.path} "$profile/machine-1-link"
      ln -s machine-1-link "$profile/machine"
      mke2fs -q -t ext4 -d "$root" -L ${label} disk.raw ${size}
    '';
    installPhase = ''
      cp disk.raw "$out"
    '';
  }
