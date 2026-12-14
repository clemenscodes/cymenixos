# Fuse

The adapter `fuse` of the port `flavors.(flavor).base.userspace_file_systems`: libfuse in its
version 3, through which an account mounts a file system in userspace without privilege, such as
`rclone mount` or `sshfs`, for the interface `linux` of the kernel. nixpkgs removed libfuse 2, which
has reached the end of its life, so the adapter offers version 3 alone. It offers its realization in
the channels `root` and `early` of the interface `linux`. In `root` it offers the package as a
program, places `fusermount3` as a privileged program at `/usr/bin`, where libfuse finds it through
the `PATH`, and writes `/etc/fuse.conf`, which allows `user_allow_other` when the setting
`mount_sharing` of the port is `machine`, and limits every account to 1000 mounts. In `early` it
loads the module of the kernel `fuse` at the start, so `/dev/fuse` exists before the first mount: no
rule of the devices loads it on demand, and without it every mount of an account fails with
`/dev/fuse not found`.

Its interface states `/usr/bin/fusermount3 --unmount` as the command of the `unmounting`, the
privileged program at its path of the root, since the program in the store unmounts nothing
without privilege.
