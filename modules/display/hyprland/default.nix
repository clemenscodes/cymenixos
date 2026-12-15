{
  inputs,
  lib,
  pkgs,
  ...
}: {config, ...}: let
  cfg = config.modules.display;
in {
  options = {
    modules = {
      display = {
        hyprland = {
          enable = lib.mkEnableOption "Enable anime titties" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.hyprland.enable) {
    programs = {
      hyprland = {
        inherit (cfg.hyprland) enable;
        package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
        portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
        xwayland = {
          inherit (cfg.hyprland) enable;
        };
      };
    };
    xdg.portal.extraPortals = lib.mkForce [
      inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland
    ];
    # The Hyprland portal keeps its PipeWire connection for its whole life. When
    # PipeWire restarts underneath it, every ScreenCast stream times out, no
    # restore token is ever handed out and each request brings up the share
    # picker again. The portal therefore goes down and comes back with PipeWire.
    systemd.user.services.xdg-desktop-portal-hyprland = {
      bindsTo = ["pipewire.service"];
      after = ["pipewire.service"];
      wantedBy = ["pipewire.service"];
    };
  };
}
