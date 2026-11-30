# Brave

The part `brave` of the adapter `chromium`: the browser Brave, built from the archive for Debian
that Brave publishes with every release, since nixpkgs removed its own on 2026-11-03. Its programs
find their libraries through the path of their wrapper, and the wrapper passes the `command_line`
of the adapter. The part offers its `features` to the adapter, which merges them into the switches
of its command line: the `activations` turn on the decoding and the encoding of video through
VA-API, and the `deactivations` turn off the detector of outdated builds, since the store updates
it. Its desktop entry, its icons and the helpers `xdg-settings` and `xdg-mime` point into the store.

A new release takes its version and the hash of its archive, the field `hash` of
`nix store prefetch-file --json` with the address of the archive.
