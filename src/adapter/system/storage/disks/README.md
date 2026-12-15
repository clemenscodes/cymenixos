# Disks

The port `system.storage.disks`: the disks of a machine, either written as images from its storage,
the pools with their partitions and file systems, the root, the boot files and the menu of its
bootloader, and the generation of every flavor, or the real disks the machine has, brought to that
storage on the machine itself. It reads the root of the storage, the disks of the machine by their
roles, the interface of every pool, of the file system of every partition and of every subpool and
volume, of the unlocking where the machine encrypts, of the endpoint where it is unlocked from afar, of the swap and of the persistence, of the
bootloader, of the kernel and of the initramfs of every flavor, and the collection of the flavors
with its default flavor, and knows no format itself.

Its interface states its `writer`, none where the adapter writes no image, the program that writes
the disks into the current directory from a generation of the machine, and its `disks`, every disk
the writer writes, each with its role, the serial of that disk, the file it writes and its
`medium`, `fixed_disk` or `optical_disc`, so whatever starts the machine attaches every disk by its
serial as the drive its medium needs.
Where the bootloader states an archive of early files, its interface also states the
`early_archive`, the file of that archive the writer leaves in the current directory, so whatever
starts the kernel of the machine without its bootloader hands it the early files of the first
start beside the initramfs. Its `storage`, none where the adapter writes images, is the document
`storage.json` of the generation, from which the command line `cymenixos` installs and migrates the
storage on the real disks, as the adapter `device` states.

The adapters are `image`, the image of a fixed disk, `optical_image`, the image of an optical disc,
and `device`, the real disks.

## The points of extension

Everything that follows plugs into the installations of the layers, the document of the adapter
`device` and the walk of `cymenixos` without a change of their concepts: a new layer states its
`installation`, `device` names it in the document, and the walk settles it as every other layer.

| Concept | How it plugs in |
|---|---|
| mdraid | a subpool adapter whose `creation` and `probe` receive the partition of its name on every disk, as LVM does, and whose interface states the array as the device of its volume |
| ZFS | a subpool adapter in the same way, its `opening` imports the pool and its `closing` exports it; native encryption stays inside its own `creation` |
| a YubiKey through challenge and response | a factor adapter whose key has the origin `file` at a path in the initramfs that its own early invocation derives; `--key-file` then names the derived key during the installation |
| smartd | a service of a flavor beside the storage, which reads the disks by the same serials and needs nothing of `device` |
| `growth` and `retention` of the boot volume | settings of the volume and of the transition, so the creation of LVM creates the volume at its first size and the service of growth takes over |
