# The declaration of ext4

What the adapters `ext4` of a partition and of a volume share: their receivers and their
implementation, which receives the block device of its file system as `device`. The root is
mounted in the initramfs by its device once the step `resumption` has run, so a machine that
hibernated resumes before anything touches its root, and once the early step of its device has
run. The mount is retried while its device is not yet there. Every other mount point is mounted by
the activation, and a file system without a mount point is mounted nowhere.

Its interface states its `writer`, the program `ext4-writer`, which gives every file of the
directory it receives to root and writes the file system with the label of its partition or its
volume into the file it receives, at the size of that file, through `mke2fs`, so a writer of a
disk knows no tool of the format.
