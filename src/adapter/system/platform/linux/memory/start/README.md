# Memory start

The program `memory-start`, which `cymenixos deploy` runs as root on the running machine to start
the system in memory, with the directory of the deployment, where the deployment unpacked the
archive of the adapter `memory_image` and maybe its seed. The platform builds it for every machine
with the program that signs files of EFI of its bootloader, the `efi_signature` of the interface of
the bootloader, and names it, with the information of its closure, beside the archive in the
`memory_image` of the generation; the deployment sends that closure to the running machine with
`nix-store --export` and `--import` first, so a machine whose own generation is older still runs
it.

It first appends the seed to the initramfs, as the start always did. Where the firmware offers EFI
variables but the running system never mounted them, as every generation before the activation
mounted them through the program `firmware-variables` of the firmware platform `uefi`, it loads `efivarfs` and mounts it itself, so an older system starts
the system in memory through the firmware as well and not through kexec. Where the machine has EFI
variables, it starts the system in memory without kexec, through the firmware, which resets every
device on its way: kexec beside the running system left the graphics of AMD of oro in a state that
only removing the standby power cleared, while every reboot through the firmware works.

- It takes the EFI system partition at the mount point the bootloader of the generation declares,
  `efi_system.mount_point` of its installation, which the platform hands it when it builds it, and
  searches no other location; where that mount point is no mount point on the running system, or the
  generation declares no EFI system partition, it has none. It writes the kernel and the
  initramfs below `EFI/cymenixos/memory` there, `kernel.efi` and `initrd.img`, where they fit with
  4 MiB to spare.
- Else it writes them below the mount point of the boot files the bootloader declares, its
  `files.mount_point`, where the firmware reads it: a block device that
  `firmware-device-path` names, of vfat, or of ext4 or btrfs whose driver of EfiFs, and on a volume
  of LVM also the volume driver, is in `EFI/cymenixos/drivers` of the EFI system partition, where
  the part `firmware_driver` of the menu of GRUB writes the drivers the firmware loads.
- Under Secure Boot, which the variable `SecureBoot` states, the signer of the bootloader signs the
  kernel, `efi-signature` of the part `signature` of the menu of GRUB, with the same race of the
  cards as every signature: the deployment forwards the socket of pcscd and the agent of GnuPG of
  the account below `/tmp/cymenixos-deployment-<port>` and names them in `PCSCLITE_CSOCK_NAME` and
  `CARD_AGENT_SOCKET`, so the card of the owner signs and its PIN is asked on the machine of the
  account. A bootloader without a signer refuses the start under Secure Boot with an error.
- It writes `BootBF00`, labelled `CymenixOS memory`, with the full device path of the file system
  of the copies, the path of the kernel below its root, and the command line of the archive with
  `initrd=` of the copy, and sets `BootNext` to it, through efivarfs with the functions of the part
  `load_option`, so the firmware starts it once.
- It restarts the machine through the init, `reboot`, two seconds later, so the session of the
  deployment ends first.

Without EFI variables, or where neither partition takes the copies, it loads the kernel with the
`kexec` of the archive and runs the `kernel_restart_probe` of the interface of the init of the
default flavor, which the platform hands it when it builds it. Where that program ends
successfully, the init that runs the machine starts the loaded kernel at its restart once the
services are stopped and the file systems are released, so it restarts through the init as well.
Where the probe ends with an error, as on a system in memory on the stick of a generation whose
init restarted into itself, or where the init states no probe, the start runs the loaded kernel
itself with `kexec --exec` two seconds later, after `sync`. The deployment checks in
every case that the machine that answers runs the expected generation of the system in memory and
ends with an error otherwise, so it never installs from another system.

Every line it prints is a log line with the seconds since its start. The program
`firmware-entry-removal` of the menu of GRUB of the installed system removes the entry, whose label
names no flavor, the copies on the EFI system partition and those below the mount point of the boot
files at the next activation.
