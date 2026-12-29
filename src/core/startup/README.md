# Startup

The structures of the channels `drivers`, `early` and `boot`, which the adapters of the kernel at
`flavors.(flavor).startup.kernel`, of the initramfs at `flavors.(flavor).startup.initramfs` and
of the bootloader at `system.startup.bootloader` read: `work.kernel`, `work.early` and
`work.boot`. They name concepts alone: no bootloader, no file system, no tool and no operating
system.

The work of a kernel is its `parameters`, its `modules` and its `tunables`, the values of the
tunables of the kernel by their names. Its `modules` are `modules.sets`, each a `module_set`, the
`path` of a set of modules in the package set of the kernel, such as the modules of a file system
that the kernel does not contain, with the `patches` added to it; `modules.start`, the modules
loaded once the machine started; `modules.refusals`, the modules of the kernel that nothing loads
by their alias; and `modules.configuration`, lines of the configuration of the loader of the
modules, such as a dependency of one module on another.

The early work of the initramfs is:

- `modules`, the modules of the kernel: `modules.start`, those it loads at its start, and
  `modules.demand`, those the image contains, which the device manager loads as their hardware
  appears and the kernel loads when it requests them;
- `phases`, its phases, each a list of invocations that the program of the initramfs runs in
  the order of the list after the modules of the start: `phases.console`, which prepare the
  console, such as the layout of its keyboard, before any invocation requests a passphrase;
  `phases.devices`, which start the device manager and settle the devices;
  `phases.block_device`, which make block devices present, such as the unlock of an encrypted
  volume or the activation of a volume group, each a `block_device_work`: the `location` of the
  storage it works on, such as `[ "system" "root" ]`, its `stage` at that location, `presence`,
  `opening` or `assembly`, and its `invocations`, so the initramfs runs the work of an
  enclosing location before the work of the locations inside it, and at one location the presence of its
  device before its opening and its opening before the assembly of what it contains. The empty
  location `[]` is the storage as a whole, before any location opens, so its work at the stage
  `opening` runs after the devices and before the work of every location of the storage;
  `phases.resumption`, which resume a hibernation once every block device is present;
  `phases.root`, which mount the root; `phases.mounts`, which mount the file systems below the
  root; `phases.persistence`, which bind the durable state onto the root once every file system is
  mounted; and `phases.completion`, which follow every other phase before the handoff, such as the
  stop of the device manager;
- `contents`, the paths the image contains beside the program of every invocation;
- `prepended_archives`, the paths of uncompressed archives that the image starts with, ahead of
  its own, such as the update of the microcode of the processor;
- `firmware`, the paths of packages of firmware, of which the image contains the files its
  modules name, such as the firmware of a network card that brings an endpoint of the unlocking
  into the network;
- `mount_points`, the mount points of the file system the work belongs to, from which the initramfs
  reads whether the machine can start without the pool below them;
- `required_paths`, the paths beyond those of the system that the start reads, such as the location
  of the persistence and the swap file, whose pool the machine therefore cannot start without.

The work of a bootloader is its `early_files`, each an `early_file`, a `path` in the initramfs
and a `source` on the machine, a file of the machine itself that the initramfs reads, such as a
key file or the location of the swap to resume from. The bootloader hands them to the initramfs
beside the image, readable with the authority of the machine alone, since an early file may be a
secret, so that none enters the store. Its `growths` are the programs that grow the volume of the
boot files, and its `measured_programs` the programs that seal something to the measurement of the
start, each a `measured_program`: its `sealing`, which the bootloader runs once it has written its
menu, and its `verification`, none or a program the bootloader runs at every start, with the
argument `start`, and after every sealing, with the argument `check`. Both receive as their first
argument the program of the starts of the bootloader, which prints one line for every start of
its menu in the order a sealing with few slots retains, separated by tabulators: the kind of the
start, the name of the bootloader or `firmware`, the kernel as the menu names it, the programs of
the firmware the start loads after the firmware itself, separated by spaces, `zero` or `none`,
whether the command line the stub of the kernel measures ends with a zero, the initramfs and
that command line. With the argument `start` it prints the line of the start that runs now, or its
kind alone where no line of the menu is that start, with `default` the kind of the default start,
and with `directory` the directory beside the menu where a measured program retains what it records.
So the bootloader knows its menu and no register of the trusted platform module, and the measured
program knows that module and no menu. Its `firmware_entries` name the flavors whose kernel the
firmware starts itself, through an entry of its own, beside the menu of the bootloader.

Its `file_systems` are the file systems that may contain its files, one for every `mount_point` of
a file system: its `root`, the path of that mount point as the readers of the bootloader and of
the firmware name it, empty for a file system whose root is mounted, and the path of a subvolume
or of a dataset in the syntax of its format where only that part is mounted; its `mount_stage`,
`start` where the activation mounts it at the start and `initramfs` where the initramfs
mounts it already, as every dataset of a pool; and its `firmware_drivers`, the images of the
drivers through which the firmware reads it, in the order it loads them, the drivers of the device
below the file system first, none where the firmware reads it on its own, as a simple format on a
partition, and nothing at all where the firmware cannot read it, as on an encrypted volume. Its
`boot_device` is the name the bootloader gives the device below the file system, such as a volume
of a volume group, which the bootloader reads first, and null where the bootloader numbers the
device by the order of the disks. Its `identity` is the `file_system_identity` by which the
bootloader finds it on any disk: the `kind` `uuid` with the identifier the file system declares
and its installation creates, or the `kind` `label` with the name of the pool whose dataset it is,
which the bootloader reads as its label, and null where the file system declares none. Its
`layers` are the `early_layer` of every layer below the file system that an image without the
store makes present, such as the activation of a volume group and the import of a pool, in their
order, and its `early_mount` the layer that mounts it, none where its adapter states none, so a
bootloader that reads the boot files itself, as a bootloader that is a kernel of its own does,
knows no tool of the storage.

An `early_layer` states its `opening`, a text of the shell that receives the directory of a mount
as its first argument, its `closing`, none or the text that undoes the opening before the image
hands over, the `programs` its texts call, linked statically, which the image writes in its
directory of programs by their names, and the `kernel` of the image, an `early_kernel`: the
`options` it builds in, the `integrations`, texts of the shell that run in the prepared source
tree of the kernel, whose path is in `kernel_tree`, and add code to it, such as a file system, and
the `inputs` those texts need in the build.
