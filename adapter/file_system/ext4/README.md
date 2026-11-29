# Ext4

The adapter `ext4` of the port `storage.file_system`. The root is mounted by its label in the
initramfs, once the module `ext4` is loaded, and retried while its device is not yet there; every
other mount point is mounted by the activation.
