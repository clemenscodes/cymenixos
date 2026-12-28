# Installation

`emulation.installation` takes the `system` and the `flavor` of any machine, its `platform`
with the adapters of the machine, such as `platform.extension [ ./src/adapter ]`, a `name` and the
`stick_serial` of a USB stick, and returns what the first installation of that machine on real
hardware needs:

- `target`, the machine with the flavor as it is;
- `stick`, an installer for a USB stick that boots the way the machine boots, as the `start` of
  the interface of its firmware states it, never the name of the adapter of the firmware:
  `grub_efi` with an EFI system partition of 300 MiB at `/efi` before its root where the start is
  `efi_application`, `grub_bios` with a BIOS boot partition of 1 MiB before its root where it is
  `boot_sector`, each declared with its type and named by the bootloader, and `grub_libreboot`
  where it is `menu_file`, whose GRUB in the flash reads the `grub.cfg` of the stick. A firmware
  whose start is `kernel_payload` boots no stick, and the installation is an error that names
  the start. Its root of ext4 declares the UUID by which GRUB finds the boot files
  of the stick, and none of the target. It retains the hardware of the machine but its disks, so its processor
  and the adapter of its model, and has one disk, `stick`, with the given serial. Its flavor is the
  flavor of the machine with `agetty` on `tty2` and a program that links `/run/installation` and
  logs root in on `tty1` without a password;
- `image`, the derivation whose `disk.raw` is the image of the stick, with the closure of the
  stick and of the target in its store, to write onto the stick by its link in `/dev/disk/by-id`;
- `minimal_stick` and `minimal_image`, the same stick and its image for a closure of the target
  that does not fit on the stick: its store contains the closure of the stick and the derivation
  of the target with the closure of its derivations, never the generation it builds, and its
  `install` builds that derivation into the store of the disks it wrote through
  `--closure-network`, substituting what a cache of the network offers, while its
  `storage_report` reads the declaration of the storage of the target from a file of its own;
  `minimal_texts` are the texts of those two commands, which the cases read;
- `rehearsal`, a gate of `emulation` that boots the same stick in QEMU from a USB stick behind
  xHCI, with the qemu adapter added to the flavor and the console and the login on `ttyS0`,
  attaches a blank disk for every disk of the machine with its serial, its `controller`, `nvme` by
  default, its `sector_size`, 512 by default, and its size `disk_size`, on the `board`, `pc` by
  default, types the commands of the stick at its prompt, and then boots the target alone the way
  its firmware boots, through OVMF, the BIOS of QEMU or the GRUB of the payload.

`/run/installation` links the commands of the stick, each with nix, kmod, efibootmgr, lvm2,
util-linux and coreutils in its `PATH`:

| Command | What it does |
|---|---|
| `modules` | follows the disks of the machine by the links whose names end in their serials, and every keyboard, which it recognizes by its keys as eudev does, up to the root of `/sys`, and checks that every module bound to a device on the way is in `initramfs_modules` of the target; a missing module, a missing disk or no keyboard is an error, before anything is written |
| `storage_report` | `cymenixos install --report` of the target: the report of every layer of its storage, present, missing, incomplete, waiting for a migration, contradicting or locked, which changes nothing |
| `install` | `cymenixos install` of the target with its closure, with every argument it receives, such as `--overwrite <serial>` |
| `boot_entry` | only for the start `efi_application`: mounts `efivarfs` where it is not mounted and writes the entry `cymenixos` for `\EFI\BOOT\BOOTX64.EFI` on the EFI system partition of every disk of the machine into the variables of the firmware, for a firmware that boots no fallback path |
| `next_entry` | only with `environment_volume`: activates the groups of LVM, mounts that volume of the boot files and writes into the bytes of its `grub/grubenv` the block with `next_entry=default`, so the GRUB of the first start of the target spends the entry with `save_env` on that volume |

The rehearsal types `/run/installation/modules`, `/run/installation/install --overwrite` with the
first serial, `/run/installation/storage_report`, for the start `efi_application` `/run/installation/boot_entry` and with
`environment_volume` `/run/installation/next_entry`, and fails on every `error: cymenixos:` and
`error: cymenixos installation:`, and the boot of the target fails on `diskfilter writes`, the
error of a GRUB that cannot write onto a volume of LVM.
