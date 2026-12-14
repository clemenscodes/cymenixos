# Kernel of the unlocker

The part `kernel` of the adapter `linux_unlocker`: a kernel small enough for the flash, built from
`tinyconfig` and the options the unlocker needs, every driver built in, since it loads no module:
the serial console and the consoles of a framebuffer and of VGA, the keyboards of PS/2 and USB, the
identity of the firmware in `/sys/class/dmi/id`, SATA through AHCI and NVMe, kexec, every
processor, since a slot of Argon2 is derived in as many lanes as the machine has processors, and the
locks of files, asynchronous input and output and the timers of POSIX that the programs of the
image use, and ext4, one of the `formats` of its interface. It has no network stack beyond the
sockets of Unix and no network driver.

Everything else it builds in comes from the parts of the start it receives, so it knows no tool of
the storage and no kind of a factor: `layer_options`, the options of the opening of the unlocking,
its factors, every layer below the boot files and their mount, such as `DM_CRYPT`, `HIDRAW`, `MTD`
or `EXT4_FS`, `integrations`, the texts of the shell that add code to its source tree, such as ZFS
through `copy-builtin` of OpenZFS, with `inputs`, the programs they need in the build. With an
integration it prepares the tree first with `MODULES`, which the probes of such code need, runs the
integrations with the path of the tree in `kernel_tree`, and builds the kernel itself without
`MODULES`. Its build fails where olddefconfig drops an option it names or builds in `INET`,
`NETDEVICES` or `MODULES`. Its output is the file `kernel`.
