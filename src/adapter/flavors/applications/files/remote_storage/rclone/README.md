# Rclone

The adapter `rclone` of the port `flavors.(flavor).applications.files.remote_storage`:
rclone, Rclone Browser and FUSE in the profile of the person, and the storage the port names by its
`name`, such as `gdrive`, on its `service`, encrypted by the remote `<name>_crypt`. The remote of a
service is a file of its own in `foreign_code`, `google_drive.conf` for Google Drive, and
`foreign_code/crypt.conf` adds the encryption and the mount above it. Its settings name the files of
the secrets, each a path the programs read while they run: the `identifier` and the `secret` of the
`client`, the `token`, and the `password` and the `salt` of the `encryption`. The `cache` of the
mount has its `mode`, `full` by default, so programs open files of the mount for writing and at
random places, and its `size`, `256M` by default, below the runtime directory of the user, and the
`polling` its `interval`, ten minutes by default, in which the mount asks the service for changes.
rclone takes these as arguments of `rclone mount`, since it reads none of them from a remote. It depends on the port
`flavors.(flavor).base.userspace_file_systems`, which offers `fusermount3` as a privileged program,
so a flavor without it is an error. The adapter puts no libfuse among the programs of the person,
since its `fusermount3` without privilege would come before the privileged one in the `PATH` and
every mount would fail with `Operation not permitted`.

Two services of the person use the storage, and each runs `configure-<name>` before anything
else, which reads the secrets at that moment and writes `.config/rclone/<name>.conf`, readable by
the person alone, so no secret reaches the store or the arguments of a process, and neither
service waits for the other. `rclone_<name>` runs `mount-<name>`, which asks the storage for its size every
30 seconds until it responds, so a start without the network waits for it instead of ending, and
then mounts the decrypted storage at `.local/share/storage/<name>`; when the service manager stops it, rclone unmounts the
storage. A mount whose rclone ended without unmounting it, as when its process was killed, answers
no request; `mount-<name>` unmounts such a mount lazily with `fusermount3` before it mounts again. `rclone_<name>_synchronization` runs `sync-<name>`, which copies the decrypted storage to
`.local/share/sync/<name>` every ten minutes, and goes on after a copy fails. The program
`unmount-<name>` ends every process that uses the mount, kills those that still use it after ten
seconds, gives up with an error where the mount is still busy after fifteen, and unmounts it with
`fusermount3`.

`<NAME>_STORAGE` and `<NAME>_SYNC`, such as `GDRIVE_STORAGE` and `GDRIVE_SYNC`, name both
directories for every session, by their absolute paths below the home of the user. Where the person
has a default manager of files, `flavors.(flavor).applications.files.manager`, the
aliases `<name>s` and `<name>sync` of the shell of the person open them in it. The copy,
`.local/share/sync/<name>`, is a directory of the home kept across starts.
