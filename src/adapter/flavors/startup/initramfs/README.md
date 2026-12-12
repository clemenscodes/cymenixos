# Initramfs

The port `flavors.(flavor).startup.initramfs`: the archive the kernel of the same flavor unpacks
and starts. Its settings are its kernel `modules`: `modules.start`, those it loads at its start,
and `modules.demand`, those it contains for a later request. It receives the early work of other
ports: their modules, the steps of the console, of the block devices, of the resumption and of
the root, archives it prepends and packages of firmware. Its interface is the `image` and `modules`, the directory of
the modules the image contains with their aliases, as `modprobe --dirname` reads it. A contributor also names `files`, each
with its `path` in the image and its `source`, such as `/bin/sh` from busybox.

Its setting `rescue` states what follows an error of its start: `omission`, the default, ends its
first process, so the kernel panics and restarts where its parameter `panic` says so, as a kernel
does without a rescue, and `shell` opens the rescue shell of the platform on the console instead.
