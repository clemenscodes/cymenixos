# Overlays and package set

`permittedInsecurePackages` in `flake.nix` names Electron 39, which has no support anymore, because
bitwarden-desktop depends on it. The entry can go once nixpkgs updates that package.

- `hyprland.nix` gives Hyprland glaze 7.2.0, because it accepts only version 7 and nixpkgs has a newer
  one. CMake would otherwise try to download it and fail in the sandbox. The overlay also drops the
  patches of the newer glaze. It can go once Hyprland accepts the glaze of nixpkgs. Every module with a
  package set of its own that contains Hyprland needs it.
- `kmod-aggregator.nix` replaces `aggregateModules` with `kmod-aggregator-fixed.nix`, which is the
  file of nixpkgs with one change. nixpkgs merges the certificates of external modules and takes the
  last lines of `modules.dep` for them, but depmod sorts that file by dependency, so modules of the
  kernel are among them, whose certificates no longer exist. The changed file skips an absent
  certificate. `callPackage` preserves `override`, which NixOS uses. A kernel without modules is
  supported as well. The overlay can go once nixpkgs is correct.
- `obs-deprecations.nix` turns two errors back into warnings. OBS deprecated
  `obs_properties_add_button`, which several plugins use with `-Werror`, and gcc refuses the lost
  `const` in `obs-utils.c` of others. The behavior does not change. The overlay belongs here: the
  module of OBS receives this package set as an argument and no other overlay reaches it. It can go
  once the plugins or nixpkgs are correct.
- `xmrig.nix` builds for the processor of the machine, because RandomX is much slower without VAES and
  AVX-512.
