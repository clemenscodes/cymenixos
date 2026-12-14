# transition_adapter_package_store_nix_daemon

The adapter of the port `package_store` over the daemon of Nix. It realises a generation with
`nix-store --realise` through the daemon, whichever account runs it: the path of a derivation,
which the daemon builds, or the path of its output, which the daemon substitutes where it is not
yet valid. An account reaches the store only as the daemon admits it. The adapter roots the
output at the link the application names, which the daemon records as an indirect root, so the
generation outlives every collection of garbage while the link exists. It finds `nix-store`
through the `PATH` of its caller and reads the generation from the link once the realisation
ends. An exit status other than success is an error that contains the standard error of
`nix-store`. It states `/nix/store/` as its store directory, below which the application names a
boot file by the path of its source.

It realises the machine generation of a configuration with `nom build` as whoever runs it, so a
private input reaches the agent of the keys of that account: the location of the request, or the
directory of the variable `FLAKE` where the request names none, with the host name of
`/etc/hostname` after `#` where the location names no attribute, followed by the output of the
request: the generation itself, `.closure` for its closure, or `.memory_image` for its image of a
system in memory, with `--accept-flake-config` and every further argument of the request. It builds into a link below the temporary directory,
reads the generation from it and removes the link, so no link `result` remains. Both `nom` and the
standard error of the build reach the terminal of the account, and an exit status other than
success is an error.
