{
  pkgs,
  username,
  machine,
  ...
}:
pkgs.writeShellScriptBin "buildprofile" ''
  nb \
    $FLAKE/#nixosConfigurations.${username}.${machine}.config.system.build.toplevel \
    -o $FLAKE/result \
    --show-trace \
    --no-eval-cache \
    --accept-flake-config "$@" &&
  sudo nix-env --profile /nix/var/nix/profiles/system --set "$(readlink -f "$FLAKE/result")"
''
