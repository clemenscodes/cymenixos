# Early archive

The archive of cpio that GRUB and limine hand to the kernel beside the initramfs, which the
platform shares as `platform.early_archive`: every early file the adapters of a machine offer to
the bootloader, a file of the machine itself that the initramfs reads,
such as the key file of an encrypted disk or the location of the swap to resume from, with its
directories, mode 0400 and owned by root, since an early file may be a secret.

Its `writer`, the program `early-archive-writer`, receives the directory the machine is rooted in,
writes the archive to `early_files/initramfs.cpio` below the boot directory there, as a draft that
replaces the archive only once it is complete, and leaves out every early file whose source does
not exist yet, such as the location of a swap file before the first start created it, since the
initramfs goes on without it. Its `invocations`, which the bootloader lists in its phases
`transition` and `boot`, run it at every start
with the root of the running machine, and a writer of a disk runs it with the directory of its
image before the first start, so the store never contains an early file.
