# Package

The package of the adapter `brave`: the browser Brave, built from the archive for Debian that Brave
publishes with every release, since nixpkgs removed its own on 2026-11-03. Its programs find their
libraries through the path of their wrapper, and the wrapper passes the `command_line` of the
adapter. The package offers its `features` to the adapter, which takes them as the default of the
features of its command line: the `activations` turn on the decoding and the encoding of video
through VA-API, and the `deactivations` turn off the detector of outdated builds, since the store
updates it. Its desktop entry, its icons and the helpers `xdg-settings` and `xdg-mime` point into
the store. The icons of Adwaita are among its inputs as a fallback alone, so the dialog of GTK that
chooses a file never lacks an icon: the icon theme that the port `flavors.(flavor).appearance.icons`
selects reaches GTK through the settings of the toolkit and takes precedence, so the package makes
no choice of a theme.

A new release takes its version and the hash of its archive, the field `hash` of
`nix store prefetch-file --json` with the address of the archive.
