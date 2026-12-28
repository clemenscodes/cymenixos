# Initramfs

The port `flavors.(flavor).startup.initramfs`: the archive the kernel of the same flavor unpacks
and starts. The modules it contains are knowledge of the system, so the port states none: the
adapter `cpio` states them in its own setting `modules`. Its adapter reads the early work
that other adapters offer in the channel `early`: their modules, the invocations of the phases of
the console, of the devices, of the block devices, of the resumption, of the root, of the mounts,
of the persistence and of the completion, archives it prepends and packages of firmware.
Its interface is the `image`. On Linux, its adapter offers `modules`, the directory of the modules
the image contains with their aliases, as `modprobe --dirname` reads it, in the channel `initramfs`
of the interface `linux`, which the platform retains in the generation. A provider also names `files`, each
with its `path` in the image and its `source`, such as `/bin/sh` from busybox.

Its setting `rescue` states what follows an error of its start: none, the default, ends its
first process, so the kernel panics and restarts where its parameter `panic` says so, as a kernel
does without a rescue, and `shell` opens the rescue shell of the platform on the console instead.

Its interface states the `image` and the `modules` it contains, every module it loads at its start
or on demand, so a check of the machine sees whether the initramfs drives the bus of every disk.
