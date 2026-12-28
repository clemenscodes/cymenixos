# transition_infrastructure_storage_closure_store_nix_store

The adapter of the port `closure_store` that reads which paths of the closure of a generation the
store below a root lacks, such as the root an installation mounts at `/mnt`, and registers the
closure there once a closure supply filled them. It creates the directories a
root needs, `nix/store`, `proc`, `sys`, `dev`, `run`, `tmp`, `etc` and `var`. The store paths
and their registration come from the files `store-paths` and `registration` of a closure
directory, where the installer brings one, and otherwise from
`nix-store --query --requisites` and `nix-store --dump-db`. Every store path that is absent below the root is listed for the supply, and the registration is loaded with
`nix-store --store <root> --option build-users-group "" --load-db`. It finds `nix-store` through the `PATH` of its caller, since
`cymenixos` also runs in an initramfs that must not contain nix, so an installer states nix among
the programs of the command that installs, as the gate `usb_installation` does. Every program that ends with an error yields an error with its invocation,
its status and its standard error.
