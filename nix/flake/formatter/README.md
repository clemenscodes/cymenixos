# Formatter

The formatter of the flake, which `nix fmt` runs: nixfmt, the official formatter of Nix, through
treefmt, with a width of 80 characters. It formats every Nix file of the new tree and leaves the
old tree, `modules` and `overlays`, and every directory `foreign_code` as they are. The gate
`format` runs the same formatter and refuses every file it would change.

The shell `devShells.<system>.machine` offers `nil` and this formatter, as `treefmt`, to the flake
of a machine, so a machine formats its files as CymenixOS does.
