# Linux

The adapter `linux` of the port `flavors.(flavor).startup.kernel`: the kernel of its `package`,
`linux` of nixpkgs by default, with its image, its modules, and the `parameters` of its port
followed by those every provider of the channel `drivers` states. The kernel of nixpkgs signs every module with a certificate of its own,
derived from the module alone, and leaves the image without them, so a kernel that trusted them all
would load thousands of certificates and print a line for each while it starts. The adapter signs
every module of its tree anew instead, those of `modules.packages` included, in
`module_signature` with one key it creates for that build alone and deletes before the build ends,
so no private key reaches the store, and rebuilds the image from the built kernel with
`rebuildImage` of nixpkgs, which inserts the one certificate of that key into the image without
compiling the kernel again. The kernel then trusts every module it loads, and none taints it with
`module verification failed`. Its modules are those of the kernel joined with every package of its own setting
`modules.packages`, such as a module built outside the tree of the kernel, which is built for that
package alone and so belongs to the adapter, in one tree with its index. A provider names a set of
modules of the package set of nixpkgs instead, by its `path` in its `modules.sets`, such as
`[ "zfs_2_4" ]` or `[ "nvidiaPackages" "latest" "open" ]`, with the `patches` the adapter adds to
the patches of that set, and the adapter builds that set for its own kernel, so a module outside
the tree always matches the kernel of the flavor. They are a program of the generation, so they appear at `/usr/lib/modules`, where kmod
finds them through `/lib/modules` and the device manager loads the module of every device.

Its setting `modules` states, beside `packages`, the modules of Linux in the structure `modules` of
`cymenixos.linux.structures.kernel`, which every kernel of Linux shares. Every module of
`modules.start` of its settings and of every provider is loaded once while the machine starts,
after the activation. The text `modules.configuration` of its settings is
`/etc/modprobe.d/machine.conf`, such as the options of a module, followed by every line of
`modules.configuration` of every provider and a line `blacklist` for every module of
`modules.refusals` of its settings and of every provider, and the `tunables` of the port and of
every provider, each a name of sysctl and its value, are `/etc/sysctl.d/machine.conf`, which
every activation loads; a provider that names a tunable of the settings decides its value.

`modules.refusals` is `snd_pcsp` by default: it and `pcspkr` both drive the speaker of a PC, the
second to load fails with `Driver 'pcspkr' is already registered`, and `snd_pcsp` offers nothing
beside a real sound card, so the kernel retains `pcspkr` and its beep.

Its parameters begin with `printk.devkmsg=on`, so the kernel retains every line a program writes to
`/dev/kmsg` instead of limiting their rate, since the programs of the start of a machine write their
output there.

It offers its realization in the channels `root`, `boot` and `kernel` of the interface linux, the
last with the tree of its modules, from which the initramfs takes the modules it contains. Its value in
the channel `root`, the modules of the kernel below `/usr/lib/modules`, the files of `modprobe.d`
and `sysctl.d` and the invocations that load them, reaches nothing in a flavor without a reader of that
channel, which still starts the kernel, whose modules for the start are in the initramfs. Where the
port states `firmware_entry`, its value in the channel `boot` names its flavor among the
`firmware_entries` of the bootloader.

It reads the parameters, the modules and the tunables that the selected adapters offer in the
channel `drivers` of the interface `linux`.
