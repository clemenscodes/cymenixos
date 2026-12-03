# transition_adapter_package_store_nix_daemon

The adapter of the port `package_store` over the daemon of Nix. It realises a generation with
`nix-store --realise` through the daemon, whichever account runs it: the path of a derivation,
which the daemon builds, or the path of its output, which the daemon substitutes where it is not
yet valid. An account reaches the store only as the daemon admits it. The adapter roots the
output at the link the application names, which the daemon records as an indirect root, so the
generation outlives every collection of garbage while the link exists. It finds `nix-store`
through the `PATH` of its caller and reads the generation from the link once the realisation
ends. An exit status other than success is an error that contains the standard error of
`nix-store`.
