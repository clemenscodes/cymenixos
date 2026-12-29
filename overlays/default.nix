{
  inputs,
  pkgs,
  lib,
  system,
  ...
}: [
  (import ./cymenixos-scripts.nix)
  (import ./hyprland.nix)
  (import ./obs-vkcapture.nix {inherit inputs;})
  (import ./obs-deprecations.nix)
  (import ./kmod-aggregator.nix)
  (import ./tongo.nix)
  (import ./vscode-powerpc-syntax.nix)
  (import ./xmrig.nix)
  inputs.lutris-overlay.overlays.lutris
  (_: _: {
    wootswitch = inputs.wootswitch.packages.${system}.default;
  })
]
