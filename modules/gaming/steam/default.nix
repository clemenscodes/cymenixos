{
  inputs,
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.gaming;
  inherit (config.modules.boot.impermanence) persistPath;
  inherit (config.modules.users) user;
in {
  imports = [
    (import ./cs2.nix {inherit inputs pkgs lib;})
  ];
  options = {
    modules = {
      gaming = {
        steam = {
          enable =
            lib.mkEnableOption "Enable steam"
            // {
              default = false;
            };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.steam.enable) {
    home-manager = lib.mkIf config.modules.home-manager.enable {
      users = {
        ${config.modules.users.user} = {
          home = {
            persistence = lib.mkIf (config.modules.boot.enable) {
              "${persistPath}" = {
                directories = [".local/share/Steam"];
              };
            };
          };
        };
      };
    };
    environment = {
      persistence = lib.mkIf (config.modules.boot.enable) {
        ${persistPath} = {
          users = {
            ${user} = {
              directories = [".steam"];
            };
          };
        };
      };
    };
    programs = {
      steam = {
        inherit (cfg.steam) enable;
        # A game exports SteamAppId/SteamGameId/SteamOverlayGameId into its
        # environment. A Steam client started from such an environment (a
        # test shell, or a game restarting Steam) passes them on to its own
        # steamwebhelper, which Steam then tracks as that game: the game shows
        # as running forever and "Stop" kills the Steam UI. Only the client
        # launcher drops them, steam-run keeps receiving them on purpose.
        package = pkgs.steam.override {
          steam-unwrapped = pkgs.steam-unwrapped.overrideAttrs (old: {
            nativeBuildInputs = (old.nativeBuildInputs or []) ++ [pkgs.makeWrapper];
            # bin_steam.sh takes the package name from its own file name and
            # only accepts "steam" or "bin_steam.sh", so the wrapper calls it
            # directly instead of renaming it like wrapProgram does.
            postInstall =
              (old.postInstall or "")
              + ''
                rm $out/bin/steam
                makeWrapper $out/lib/steam/bin_steam.sh $out/bin/steam \
                  --unset SteamAppId \
                  --unset SteamGameId \
                  --unset SteamOverlayGameId
              '';
          });
        };
        protontricks = {
          inherit (cfg.steam) enable;
        };
        gamescopeSession = {
          enable = false;
        };
        remotePlay = {
          openFirewall = cfg.steam.enable;
        };
        localNetworkGameTransfers = {
          openFirewall = cfg.steam.enable;
        };
        dedicatedServer = {
          openFirewall = cfg.steam.enable;
        };
        extraCompatPackages = [pkgs.proton-ge-bin];
      };
    };
  };
}
