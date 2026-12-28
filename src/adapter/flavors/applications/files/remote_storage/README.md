# Remote storage

The port `flavors.(flavor).applications.files.remote_storage`, an `Option`: the clients of the
storage of a remote service that an account mounts and copies into the home, so the files of the
service are there to browse and stay there without the network, a list of adapters side by side: its
node selects them by their names in `adapter`, such as `adapter = [ "rclone" ];`, and retains the
settings of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its settings name the storage: its `name`, by which the account reaches it, such as `gdrive`, and its
`service`, the kind of remote service it lives on, `google_drive` so far. Neither has a default,
since only the account knows the storage they retain.

The rest says what the account does with the storage, and each part is absent by default, so a
storage without them only configures its client:

- `mount`, the storage as a directory of the home, with its `location` relative to the home, such
  as `.local/share/storage/gdrive`, and an optional `alias` of the shell that opens it in the
  default manager of files.
- `synchronization`, a copy of the storage in the home, with its `location`, its `interval`, a
  duration such as `{ milliseconds = 600000; }`, its `direction`, `download` from the storage into
  the home or `upload` from the home onto the storage, and an optional `alias` like the one of the
  mount.
- `encryption`, a layer that encrypts every file on the service, whose `file_names` are
  `standard`, `obfuscation` or `null`, none, and whose `directory_names`, a boolean, `true` by default,
  state whether the names of the directories are encrypted;
  both follow the client where the account states `encryption = { };`.

Its interface offers the `aliases` of the mount and of the synchronization, which the shell reads.
