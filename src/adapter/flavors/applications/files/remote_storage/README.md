# Remote storage

The port `flavors.(flavor).applications.files.remote_storage`, an `Option`: the storage of a
remote service that a person mounts and copies into the home, so the files of the service are
there to browse and stay there without the network.

Its settings name the storage: its `name`, by which the person reaches it, such as `gdrive`, and
its `service`, the kind of remote service it lives on, `google_drive` so far. Neither has a
default, since only the person knows the storage they keep.
