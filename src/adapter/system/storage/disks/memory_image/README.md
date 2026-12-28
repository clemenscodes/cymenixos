# Memory image

The adapter `memory_image` of the port `system.storage.disks`: the image of a system that lives in
memory and starts through a one-shot entry of the firmware or through kexec, the archive
`memory.tar`, which its writer writes in the current
directory and which its interface names with the role and the serial of the first disk of the
pool of the root as a memory archive. A system of installation that a deployment over SSH starts
on a running machine is a machine whose disks have this adapter.

The archive contains four files. `kernel` is the image of the kernel of the default flavor.
`initrd` is the image of its initramfs, filled up with zeros to a multiple of four bytes, since the kernel finds a following
archive only at such an offset and skips the zeros, followed by a second archive of cpio that contains the root partition as a file of
squashfs below the identifier of its pool, so the root is inside the initramfs, where the pool
`memory` finds it, and the initramfs mounts it read only below a layer in memory, as the file system
`squashfs` of the root states. `parameters` is the command line of the kernel, the parameters of
the kernel of the default flavor and its activation at the location of the generation below
`/usr/lib`. `kexec` is kexec of the package
`kexec-tools`, linked statically, so a machine without it loads the image all the same. A root of
another format, a root in a pool whose `medium` is not
`memory_archive` and a root on a volume of a subpool are
errors at the adapter.

The root contains the generation of the machine as the first generation of the profile
`/nix/var/nix/profiles/cymenixos`, the mount points of the system and every package of the
generation below `/usr/lib`, and nothing below `/nix/store`, so the system in memory retains one copy
of every package and starts and runs without the store. The writer takes
the generation as its first argument and the capacity of the archive, such as `2G`, as its second,
and an archive larger than it is an error. The writer writes the boot files of the bootloader into
a tree it removes, since the system in memory reads none of them. The generation of a machine names
its archive beside the program that starts it, as the README of the part `memory_start` of the
platform states.
