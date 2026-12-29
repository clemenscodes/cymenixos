{
  pkgs,
  lib,
  ...
}: {
  config,
  system,
  ...
}: let
  cfg = config.modules.networking;
  nameservers = [
    "1.1.1.1"
    "8.8.4.4"
    "194.242.2.2"
  ];
in {
  options = {
    modules = {
      networking = {
        torrent = {
          enable = lib.mkEnableOption "Use mullvad DNS" // {default = false;};
          mullvadAccountSecretPath = lib.mkOption {
            type = lib.types.path;
          };
          mullvadDns = lib.mkEnableOption "Use mullvad DNS" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.torrent.enable) {
    environment = {
      systemPackages = with pkgs; [
        wireguard-tools
        qbittorrent
      ];
      persistence = {
        ${config.modules.boot.impermanence.persistPath} = {
          directories = [
            "/etc/mullvad-vpn"
            "/var/cache/mullvad-vpn"
          ];
          users = {
            ${config.modules.users.user} = {
              directories = [
                ".config/Mullvad VPN"
                ".config/qBittorrent"
              ];
            };
          };
        };
      };
    };
    networking = lib.mkIf (cfg.torrent.mullvadDns) {
      inherit nameservers;
    };
    services = {
      mullvad-vpn = {
        inherit (cfg.torrent) enable;
        gui = {
          enable = true;
        };
      };
    };
    systemd = {
      services = {
        mullvad-daemon = {
          postStart = let
            mullvad = config.services.mullvad-vpn.package;
          in ''
            while ! ${mullvad}/bin/mullvad status >/dev/null; do sleep 1; done
            account="$(${pkgs.bat}/bin/bat ${cfg.torrent.mullvadAccountSecretPath} --style=plain)"
            current_account="$(${mullvad}/bin/mullvad account get | grep "account:" | sed 's/.* //')"
            if [[ "$current_account" != "$account" ]]; then
              ${mullvad}/bin/mullvad account login "$account"
            fi
            ${mullvad}/bin/mullvad auto-connect set on
            ${mullvad}/bin/mullvad lan set allow
            ${mullvad}/bin/mullvad dns set default \
                --block-ads --block-trackers --block-malware --block-gambling --block-adult-content --block-social-media
            ${mullvad}/bin/mullvad disconnect
            sleep 0.1
            ${mullvad}/bin/mullvad connect
          '';
        };
      };
    };
  };
}
