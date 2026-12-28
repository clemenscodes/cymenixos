# Linux

The adapter `linux` of the port `system.storage`: the root of the file hierarchy of Linux, `/`,
which the initramfs of every flavor mounts from the file system the root names before it switches
into it. Its interface states the root of its node, and the checks of the root that
`root_errors` of `src/core/storage` states are its errors.

It reads every subpool of every depth by its location, so it checks what no subpool sees of the
subpool above it: a subpool below a volume of a subpool whose volumes are datasets is an error. And
it is the top of the chain of growth of a volume whose layer above is a subpool, such as the volume
`vault` of LVM with its pool of ZFS: it reads the settings of the volume from the subpool that
contains it, the growth that subpool states for the volume, the growth of the unlocking where the
volume is encrypted and the growth of the subpool below the volume, and offers the programs of
`platform.volume_growth` as its realization in the channels `boot` and `services` of the interface
linux, for the bootloader and the init. The reserve of such a volume is the
free space of the subpool below it, which the `free_space` of that subpool prints, since its
datasets share it; a chain that lacks a tool, or a subpool below it that states no free space, is
an error.
