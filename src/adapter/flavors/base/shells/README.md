# Shells

The port `flavors.(flavor).base.shells.(shell)`: the configuration a login shell reads for every
account that logs in with it. Every entry is one shell with its adapter, and its
`program_directories`, such as `$HOME/.local/bin`, come before every other directory of the `PATH`
of that shell, in their order.
