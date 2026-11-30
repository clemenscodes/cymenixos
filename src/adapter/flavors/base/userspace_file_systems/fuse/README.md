# Fuse

The adapter `fuse` of the port `flavors.(flavor).base.userspace_file_systems`: libfuse in its
versions 2 and 3, through which an account mounts a file system in userspace without privilege, such
as `rclone mount`, `sshfs` or an AppImage. It offers both packages as programs, places `fusermount`
and `fusermount3` as privileged programs at `/usr/bin`, where libfuse finds them through the `PATH`,
and writes `/etc/fuse.conf`, which allows `user_allow_other` when the setting `mount_sharing` of the
port is `machine`, and limits every account to 1000 mounts.
