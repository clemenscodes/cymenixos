# transition_adapter_storage_closure_store_nix_store

The adapter of the port `closure_store` that copies the closure of a generation into the store
below a root, such as the root an installation mounts at `/mnt`. It creates the directories a
root needs, `nix/store`, `proc`, `sys`, `dev`, `run`, `tmp`, `etc` and `var`. The store paths
and their registration come from the files `store-paths` and `registration` of a closure
directory, where the installer brings one, and otherwise from
`nix-store --query --requisites` and `nix-store --dump-db`. Every store path that is absent
below the root is copied with `cp --archive`, the registration is loaded with
`nix-store --store <root> --option build-users-group "" --load-db`, and the adapter reports how
many paths it copied. It finds `nix-store` and `cp` through the `PATH` of its caller, since
`cymenixos` also runs in an initramfs that must not contain nix, so an installer states nix among
the programs of the command that installs, as the gate `usb_installation` does. Every program that ends with an error yields an error with its invocation,
its status and its standard error.
