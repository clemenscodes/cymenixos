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
  (final: _: {
    wootswitch = final.rustPlatform.buildRustPackage {
      pname = "wootswitch";
      version = "0.1.0";
      src = inputs.wootswitch;
      cargoLock.lockFile = "${inputs.wootswitch}/Cargo.lock";
      nativeBuildInputs = [final.pkg-config final.installShellFiles];
      buildInputs = [final.udev];
      doCheck = false;
      postInstall = ''
        installShellCompletion --cmd wootswitch \
          --bash <($out/bin/wootswitch completions bash) \
          --zsh <($out/bin/wootswitch completions zsh)
      '';
    };
  })
  # HDR screencopy: patched Hyprland (wlr-screencopy v4 color_info) and xdph
  # (reads color_info, forwards colorimetry to PipeWire).
  # PQ/HLG/P3 primaries are guarded by #ifdef in xdph; no pipewire patch needed
  # since Hyprland screencopy output is always scRGB linear (ext_linear + bt2020).
  # ((import ./hyprland-patched.nix) {inherit inputs system;})
  # HDR screencopy: patch OBS linux-pipewire plugin to prefer 10-bit formats
  # and map BT.2020 color matrix → VIDEO_CS_2100_PQ for correct HDR rendering.
  # (import ./obs-patched.nix)
]
