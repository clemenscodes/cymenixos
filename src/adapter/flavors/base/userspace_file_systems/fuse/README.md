# Fuse

The adapter `fuse` of the port `flavors.(flavor).base.userspace_file_systems`: libfuse in its
version 3, through which an account mounts a file system in userspace without privilege, such as
`rclone mount` or `sshfs`. nixpkgs removed libfuse 2, which has reached the end of its life, so the
adapter offers version 3 alone. It offers the package as a program, places `fusermount3` as a
privileged program at `/usr/bin`, where libfuse finds it through the `PATH`, and writes
`/etc/fuse.conf`, which allows `user_allow_other` when the setting `mount_sharing` of the port is
`machine`, and limits every account to 1000 mounts.
