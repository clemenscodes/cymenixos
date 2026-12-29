{
  inputs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules.gaming;
  pkgs = import inputs.nixpkgs {
    inherit system;
    config = {
      allowUnfreePredicate = pkg:
        builtins.elem (lib.getName pkg) [
          "steam"
          "steam-original"
          "steam-run"
          "steam-unwrapped"
          "rpcs3"
        ];
    };
    overlays = [
      (inputs.lutris-overlay.overlays.lutris)
      (import ../../overlays/hyprland.nix)
    ];
  };
  inherit (config.modules.boot.impermanence) persistPath;
  inherit (config.modules.users) name;
in {
  imports = [
    (import ./emulation {inherit inputs pkgs lib;})
    (import ./fortnite {inherit inputs pkgs lib;})
    (import ./gamemode {inherit inputs pkgs lib;})
    (import ./heroic {inherit inputs pkgs lib;})
    (import ./hyprland {inherit inputs pkgs lib;})
    (import ./lutris {inherit inputs pkgs lib;})
    (import ./mangohud {inherit inputs pkgs lib;})
    (import ./nexusmods {inherit inputs pkgs lib;})
    (import ./steam {inherit inputs pkgs lib;})
    (import ./umu {inherit inputs pkgs lib;})
    (import ./w3champions {inherit inputs pkgs lib;})
  ];
  options = {
    modules = {
      gaming = {
        enable = lib.mkEnableOption "Enable gaming" // {default = false;};
      };
    };
  };
  config = lib.mkIf (cfg.enable) {
    environment = {
      systemPackages = with pkgs; [winetricks];
      persistence = {
        ${persistPath} = {
          users = {
            ${name} = {
              directories = ["Games"];
            };
          };
        };
      };
    };
  };
}
