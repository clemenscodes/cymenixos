# Startup

The structures that the ports of the start of a machine receive, which the kernel at
`flavors.(flavor).startup.kernel`, the initramfs at `flavors.(flavor).startup.initramfs` and the
bootloader at `system.startup.bootloader` declare as their reception: `work.kernel`,
`work.early` and `work.boot`.

The work of a kernel is its `parameters`, its `modules` and its `tunables`, the values of the
tunables of the kernel by their names. Its `modules` are `modules.sets`, each a `module_set`, the
`path` of a set of modules in the package set of the kernel, such as `[ "zfs_2_4" ]`, with the
`patches` added to it; `modules.start`, the modules loaded once the machine started;
`modules.refusals`, the modules of the kernel that nothing loads by their alias; and
`modules.configuration`, lines of the configuration of modprobe, such as a `softdep`.

The early work of an initramfs is:

- `modules`, the modules of the kernel: `modules.start`, those it loads at its start, and
  `modules.demand`, those the image contains, which the device manager loads as their hardware
  appears and the kernel loads when it requests them;
- `steps`, its steps: `steps.devices`, which start the device manager and settle the devices after
  the modules; `steps.console`, which prepare the console, such as the layout of its
  keyboard, before any step requests a passphrase; `steps.block_device`, which make block devices
  present, such as the unlock of an encrypted volume or the activation of a volume group;
  `steps.resumption`, which resume a hibernation once every block device is present;
  `steps.root`, which mount the root and its file systems; and `steps.completion`, which follow
  every other step before the handoff, such as the stop of the device manager;
- `contents`, the paths the image contains beside the program of every step;
- `prepended_archives`, the paths of uncompressed archives of cpio that the image starts with,
  ahead of its own, such as the update of the microcode of the processor;
- `firmware`, the paths of packages of firmware with their files below `lib/firmware`, of which
  the image contains what its modules name, such as the firmware of a network card that brings
  an endpoint of the unlocking into the network.

The work of a bootloader is its `early_files`, each an `early_file`, a `path` in the initramfs and a
`source` on the machine, a file of the machine itself that the initramfs reads, such as a key file
or the location of the swap to resume from. The bootloader hands them to the initramfs beside its
image, readable with the authority of the machine alone, since an early file may be a secret, so
that none enters the store. Its `growths` are the programs that grow the volume of the boot files,
and its `measured_programs` the programs that receive the measurement of the start, a program of the
bootloader that prints the predicted PCRs of every entry of its menu, as their only argument, once
the bootloader has written its menu, such as the program that seals the host key of an endpoint in
the TPM. Its `firmware_entries` name the flavors whose kernel the firmware starts itself, through an
entry of its own, beside the menu of the bootloader. Its `firmware_drivers` are the drivers through
which the firmware reads a file system, each a set of the `images` of drivers of UEFI, in the order
the firmware loads them, the driver of the device below the file system first, and the
`mount_points` of that file system; a set without images states a file system the firmware reads
on its own.