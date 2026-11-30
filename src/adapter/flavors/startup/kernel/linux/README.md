# Linux

The adapter `linux` of the port `flavors.(flavor).startup.kernel`: the kernel of its `package`,
`linux` of nixpkgs by default, with its image, its modules, and its `parameters` followed by those
every contributor states. Its modules are those of the kernel joined with every package of
`modules.packages`, such as a module built outside the tree of the kernel, in one tree with its
index. They are a program of the generation, so they appear at `/usr/lib/modules`, where kmod
finds them through `/lib/modules` and the device manager loads the module of every device.

Every module of `modules.start` is loaded once while the machine starts, after the activation.
The text `modules.configuration` is `/etc/modprobe.d/machine.conf`, such as the options of a
module, followed by a line `blacklist` for every module a contributor names in
`blacklisted_modules`, and the `tunables` of the settings and of every contributor, each a name of sysctl and its value,
are `/etc/sysctl.d/machine.conf`, which every activation loads; a contributor that names a
tunable of the settings decides its value.
