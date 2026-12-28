marker=/sysroot/var/lib/cymenixos/tree
tree=""
read -r -a kernel_parameters < /proc/cmdline
for kernel_parameter in "${kernel_parameters[@]}"; do
  if [ "${kernel_parameter%%=*}" = cymenixos.tree ]; then
    tree="${kernel_parameter#*=}"
  fi
done
if [ -z "$tree" ]; then
  echo "flavor-overlay: the boot entry names no tree, so the root stays as it is"
  rm --force "$marker"
  exit 0
fi
if ! mountpoint --quiet /sysroot/usr/lib; then
  echo "flavor-overlay: the packages are on the root, so the root stays as it is"
  rm --force "$marker"
  exit 0
fi
if [ ! -d "/sysroot$tree" ]; then
  echo "flavor-overlay: the tree $tree is absent, so the root stays as it is"
  rm --force "$marker"
  exit 0
fi
package_source=$(findmnt --noheadings --nofsroot --output SOURCE --mountpoint /sysroot/usr/lib)
package_directory=$(findmnt --noheadings --output FSROOT --mountpoint /sysroot/usr/lib)
package_file_system=""
file_system_mounts=$(findmnt --raw --noheadings --nofsroot --output TARGET,FSROOT --source "$package_source")
while read -r encoded_target file_system_root; do
  printf -v target %b "$encoded_target"
  if [ "$file_system_root" = / ] && [ "${target#/sysroot/}" != "$target" ]; then
    package_file_system="$target"
  fi
done <<< "$file_system_mounts"
if [ "$package_directory" = / ] || [ -z "$package_file_system" ]; then
  echo "flavor-overlay: the packages fill a file system of their own, which leaves no location for the work of an overlay, so the root stays as it is"
  rm --force "$marker"
  exit 0
fi
package_upper="$package_file_system$package_directory"
package_work="$package_file_system/var/lib/cymenixos/overlay/packages/work"
disk=/var/lib/cymenixos/overlay/disk
mkdir --parents /sysroot/var/lib/cymenixos/overlay/mutations /sysroot/var/lib/cymenixos/overlay/work /mnt/flavor "$disk"
mount --bind /sysroot "$disk"
mount --types overlay overlay \
  --options "lowerdir=/sysroot$tree,upperdir=$disk/var/lib/cymenixos/overlay/mutations,workdir=$disk/var/lib/cymenixos/overlay/work" \
  /mnt/flavor
mkdir --parents /mnt/flavor/dev /mnt/flavor/proc /mnt/flavor/sys /mnt/flavor/run
mkdir --parents "$package_work"
mount --types overlay overlay \
  --options "lowerdir=/mnt/flavor/usr/lib,upperdir=$package_upper,workdir=$package_work" \
  /mnt/flavor/usr/lib
mount_targets=$(findmnt --raw --noheadings --output TARGET | sort --unique)
while IFS= read -r encoded_target; do
  printf -v target %b "$encoded_target"
  case "$target" in
  /sysroot/usr/lib) continue ;;
  /sysroot/*) ;;
  *) continue ;;
  esac
  if ! mountpoint --quiet "$target"; then
    continue
  fi
  relative="${target#/sysroot}"
  if [ -d "$target" ]; then
    mkdir --parents "/mnt/flavor$relative"
  else
    mkdir --parents "$(dirname "/mnt/flavor$relative")"
    touch "/mnt/flavor$relative"
  fi
  mount --move "$target" "/mnt/flavor$relative"
done <<< "$mount_targets"
mkdir --parents "/mnt/flavor$disk"
mount --move "$disk" "/mnt/flavor$disk"
umount --lazy /sysroot
mount --move /mnt/flavor /sysroot
mkdir --parents "${marker%/*}"
printf '%s\n' "$tree" > "$marker"
echo "flavor-overlay: the tree $tree is the root"
