# Ownership

The contribution every declaration of a file system adds for the `owner` of its node: where a file
system states its `owner` and its `mount_point`, a step of every activation, `ownership
<mount point>`, after the activation has realized the accounts, gives the root of the mounted file
system to that owner through `chown`, such as a pool of data at `/mnt/data` to the person who keeps
data there. The initramfs mounts the file system before any account exists, so the owner follows
at the activation.
