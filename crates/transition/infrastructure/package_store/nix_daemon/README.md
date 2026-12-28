# transition_infrastructure_package_store_nix_daemon

The adapter of the port `package_store` over Nix. It reads the closure of the paths the
application names with `nix path-info --json --recursive`: every package with its references,
whichever way the account reaches the store. Where that query fails, as on a store that its
system mounts read only, such as the image of the store of a gate, it asks again with
`--store local?read-only=true` and the feature `read-only-local-store`, so a start reads its
closure from any store. It finds `nix` through the `PATH` of its caller, and an exit status other
than success is an error that contains the standard error of `nix`. It states `/nix/store/` as its
store directory, below which the application names a boot file by the path of its source.

It protects the store at every start: where `/nix/store` is no read only mount yet, it binds the
store onto itself and remounts that binding read only, through the calls of the kernel, so no
process writes the store, the source of the bytes a switch writes again below `/usr/lib`, while Nix
itself still writes it, since Nix mounts its store writable in a namespace of mounts of its own.

It realises the machine generation of a configuration with `nom build` as whoever runs it, so a
private input reaches the agent of the keys of that account: the location of the request, or the
directory of the variable `FLAKE` where the request names none, with the host name of
`/etc/hostname` after `#` where the location names no attribute, followed by the output of the
request: the generation itself, `.closure` for its closure, or `.memory_image` for its image of a
system in memory, with `--accept-flake-config` and every further argument of the request. It builds into a link below the temporary directory,
reads the generation from it and removes the link, so no link `result` remains. Both `nom` and the
standard error of the build reach the terminal of the account, and an exit status other than
success is an error.
