# Scripted stage 1

nixpkgs removed the scripted stage 1, the init of the initrd written in bash, in favor of systemd.
CymenixOS sets `boot.initrd.systemd.enable` to false and depends on the scripted one:

- `modules/disk` sets `boot.initrd.luks.yubikeySupport` and the option `yubikey` of the LUKS devices.
  The root itself opens with a passphrase.
- `modules/boot/impermanence` wipes the btrfs root through `boot.initrd.postDeviceCommands`.

This directory contains the files of nixpkgs 6774f7bc253789b113a4f39285dc0fa100abeacc, the last
revision a machine of ours was built with before the removal. `disabledModules` turns off the
modules of nixpkgs that they replace. It is the complete set of files that the removal touched, so
the files fit each other. Three references that point out of the tree of nixpkgs use `modulesPath`:
`../build.nix` and `../../../lib/from-env.nix` in `top-level.nix`, and the test key in
`initrd-ssh.nix`.

Other modules of nixpkgs lost only their hooks of the scripted stage 1. These files add the hooks,
word for word from the same revision, and the rest of the module remains that of nixpkgs:

| File | What it adds |
|---|---|
| `config/console.nix` | the keymap and font of the initrd; without it the passphrase is typed with the US layout |
| `tasks/filesystems/btrfs.nix` | the program btrfs and the scan of devices, which the wipe needs |
| `tasks/filesystems/ext.nix` | `e2fsck`, `tune2fs` and the modules of ext2 and ext4 |
| `tasks/filesystems/vfat.nix` | `fsck.vfat` |
| `tasks/lvm.nix` | the tools of thin provisioning and VDO, and `lvm.conf` |

The hooks of plymouth, swraid, multipath, encrypted devices, an iSCSI root and the other file systems
are absent, because CymenixOS does not use them. On every update of nixpkgs, check whether the files
that this directory replaces still look the same there.

## Details of the files

- `luksroot.nix` stores secrets in a ramfs, never in a tmpfs, because a tmpfs may be swapped to disk.
  It disables the echo of the terminal for the whole stage, since `read -s` alone lets characters
  through between two calls.
- `ecb` is a module of its own because `modprobe --show-depends xts` does not name it.
- `stage-1.nix` copies programs and their libraries and rewrites them with `patchelf`, instead of
  including whole packages.
- The rule for `cdrom_id` uses `ID_CDROM_MEDIA`, because QEMU does not answer the SCSI command that
  yields the number of tracks, and the installation CD needs its label:
  https://bugzilla.redhat.com/show_bug.cgi?id=609049.
- `initrd-ssh.nix` drops the first character of a hash in the names of files in the initrd, because
  Nix refuses the hash of a store path there. sshd refuses keys that everybody may read, so their mode
  changes first. sshd ends before stage 2, unless `/.keep_sshd` exists.
- `initrd-secrets.nix` writes secrets to `/.initrd-secrets` first, because the tmpfs on `/run` would
  otherwise hide them.
- The init in `top-level.nix` must not be a symlink, because the builder of GRUB would resolve it.
