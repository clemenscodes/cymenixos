# Early archive

The archive of cpio that GRUB hands to the kernel beside the initramfs: every early file the ports
of a machine contribute to the bootloader, a file of the machine itself that the initramfs reads,
such as the key file of an encrypted disk or the location of the swap to resume from, with its
directories, mode 0400 and owned by root, since an early file may be a secret. The steps of the
transition write it to `early_files/initramfs.cpio` below the boot directory, as a draft that
replaces the archive only once it is complete, so the store never contains an early file.
