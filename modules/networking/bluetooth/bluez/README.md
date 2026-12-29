# BlueZ

The package follows nixpkgs. One patch replaces a symbol that musl lacks. `--enable-deprecated` builds
`ciptool`, `sdptool` and `rfcomm`, and the build adds further tools that upstream does not install.
`statedir` prevents that the installation creates `/var/lib/bluetooth`. `test-mesh-crypto` is
disabled, because it needs options of the kernel that a builder may lack:
https://github.com/NixOS/nixpkgs/issues/204418.
