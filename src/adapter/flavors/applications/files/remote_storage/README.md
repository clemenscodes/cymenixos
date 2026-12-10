# Remote storage

The port `flavors.(flavor).applications.files.remote_storage`, an `Option`: the clients of the
storage of a remote service that a person mounts and copies into the home, so the files of the
service are there to browse and stay there without the network, a list of adapters side by side: its
node selects them by their names in `adapter`, such as `adapter = [ "rclone" ];`, and keeps the
settings of each under `adapters.<name>`, and every adapter it selects is an instance of its own at
`adapters.<name>`.

Its settings name the storage: its `name`, by which the person reaches it, such as `gdrive`, and its
`service`, the kind of remote service it lives on, `google_drive` so far. Neither has a default,
since only the person knows the storage they keep.
