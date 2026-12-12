# Rclone

The adapter `rclone` of the port `flavors.(flavor).applications.files.remote_storage`: rclone in the
profile of the person, and the storage the port names by its `name`, such as `gdrive`, on its
`service`. The remote of a service is a file of its own in `foreign_code`, `google_drive.conf` for
Google Drive. Where the port states an `encryption`, `foreign_code/crypt.conf` adds the remote
`<name>_crypt` above it, with the encryption of the names the port states, and
`foreign_code/files.conf` adds the remote `<name>_files`, which the mount and the synchronization
reach: the crypt where the storage is encrypted, the remote of the service where it is not.

Its settings name the files of the secrets, each a path the programs read while they run: the
`identifier` and the `secret` of the `client`, the `token`, and, for an encrypted storage, the
`password` and the `salt` of the `encryption`; an encrypted storage without them is an error at
`adapters.rclone.secret_files.encryption`. Every other setting keeps the default of rclone until the
person states it:

- `cache` of the mount: its `mode`, `off` by default, its `size`, no limit by default, and its
  `directory`, `cache` for the cache directory of rclone or `runtime` for the runtime directory of
  the user, which lives in memory.
- `polling` of the mount: its `interval`, a minute by default, in which the mount asks the service
  for changes.
- `synchronization`: its `transfers`, 4 by default, its `bandwidth`, such as `8.5M`, no limit by
  default, and its `checks`, `interleaving` by default or `precedence`, which checks every file
  before the first transfer.
- `browser`: `presence` adds Rclone Browser to the programs of the person, `absence` by default.

rclone takes these as arguments, since it reads none of them from a remote. It depends on the port
`flavors.(flavor).base.userspace_file_systems`, whose interface names the command of `unmounting`,
such as the privileged `fusermount3 --unmount` of its adapter `fuse`, so a flavor without it is an
error. The adapter puts no libfuse among the programs of the person, since its `fusermount3` without
privilege would come before the privileged one in the `PATH` and every mount would fail with
`Operation not permitted`.

`configure-<name>` reads the secrets at that moment and writes `.config/rclone/<name>.conf`,
readable by the person alone, so no secret reaches the store or the arguments of a process. Every
service runs it before anything else, so neither waits for the other. Where the port states a
`mount`, the service `rclone_<name>` runs `mount-<name>`, which asks the storage for its size every
30 seconds until it responds, so a start without the network waits for it instead of ending, and
then mounts the storage at the location of the mount; when the service manager stops it, rclone
unmounts the storage. A mount whose rclone ended without unmounting it, as when its process was
killed, answers no request; `mount-<name>` unmounts such a mount lazily with the command of
`unmounting` of the file systems before it mounts again. The program `unmount-<name>` ends every
process that uses the mount, kills those that still use it after ten seconds, gives up with an error
where the mount is still busy after fifteen, and unmounts it with that command.

Where the port states a `synchronization`, the service `rclone_<name>_synchronization` runs
`sync-<name>`, which copies the storage into its location, or that location onto the storage for an
`upload`, once in every interval, and goes on after a copy fails. That location is a directory of
the home kept across starts.

`<NAME>_STORAGE` and `<NAME>_SYNC`, such as `GDRIVE_STORAGE` and `GDRIVE_SYNC`, name the location of
the mount and of the synchronization for every session, by their absolute paths below the home of
the user. Where the person has a default manager of files,
`flavors.(flavor).applications.files.manager`, the `alias` of the mount and of the synchronization
opens each in it.
