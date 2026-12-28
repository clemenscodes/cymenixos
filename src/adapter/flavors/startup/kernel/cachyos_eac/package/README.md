# Package

The kernel of CachyOS for EAC and its signed modules: the packages `linux-cachyos-eac` and, for
every set of modules a provider of the channel `drivers` names, the package of CachyOS signed for
it, each fetched from the archive of CachyOS at its version and hash. It unpacks them, retains
`vmlinuz` as `bzImage`, the modules below `lib/modules/<release>` and indexes them with `depmod`.
