# Userspace file systems

The port `flavors.(flavor).base.userspace_file_systems`: the file systems an account mounts in
userspace without privilege. Its `mount_sharing` states whether the mounts of an account stay
with its `account`, as by default, or whether it may share them with every account of the
`machine`.
