{
  inputs,
  lib,
  pkgs,
  ...
}: {config, ...}: let
  cfg = config.modules.display;
  inherit (config.modules.boot.impermanence) persistPath;
  inherit (config.modules.users) name;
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
    environment.persistence = lib.mkIf config.modules.boot.enable {
      ${persistPath}.users.${name}.directories = [
        {
          directory = ".local/share/xdg-desktop-portal-hyprland";
          mode = "0700";
        }
      ];
    };
    xdg.portal.extraPortals = lib.mkForce [
      inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland
    ];
    systemd.user.services.xdg-desktop-portal-hyprland = {
      bindsTo = ["pipewire.service"];
      after = ["pipewire.service"];
      wantedBy = ["pipewire.service"];
    };
  };
}
