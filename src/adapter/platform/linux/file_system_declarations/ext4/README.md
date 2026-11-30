# The declaration of ext4

What the adapters `ext4` of a partition and of a volume share: their receivers and their
implementation, which receives the block device of its file system as `device`. The root is
mounted in the initramfs by its device once the step `resumption` has run, so a machine that
hibernated resumes before anything touches its root, and once the early step of its device has
run. The mount is retried while its device is not yet there. Every other mount point is mounted by
the activation, and a file system without a mount point is mounted nowhere.
