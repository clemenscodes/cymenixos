# Disk image

An image of a disk with a file system ext4 of its label and size, which contains the closure of a
generation and of every extra path in `/nix/store`, the generation as the first generation of the
profile `/nix/var/nix/profiles/cymenixos`, its kernel and its initramfs in the boot directory of
its bootloader, the menu of its bootloader with the entry of the generation, and the mount points
of the system. The paths of the menu are relative to the mount point of the bootloader.
