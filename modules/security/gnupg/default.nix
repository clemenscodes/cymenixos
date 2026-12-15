{
  inputs,
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.security;
  inherit (config.modules.users) user;
  # Every request of a PIN of the agent, such as the signature of a commit,
  # appears on this machine and on every machine whose agent is forwarded
  # below /run/user/<id>/gnupg-remote at once; the first answer wins.
  cardPinentry = import ../../../src/adapter/flavors/applications/keys/agent/gnupg/card_pinentry {
    packages = pkgs;
    identifier_variables = ["SUDO_UID"];
    display_prompt = lib.getExe pkgs.pinentry-gnome3;
  };
  agentPinentry = pkgs.writeShellApplication {
    name = "agent-pinentry";
    text = ''
      export CARD_LOCAL_PINENTRY=${lib.getExe pkgs.pinentry-gnome3}
      exec ${lib.getExe cardPinentry}
    '';
  };
in {
  options = {
    modules = {
      security = {
        gnupg = {
          enable =
            lib.mkEnableOption "Enable gnupg"
            // {
              default = false;
            };
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.gnupg.enable) {
    environment = {
      persistence = lib.mkIf config.modules.boot.enable {
        "${config.modules.boot.impermanence.persistPath}" = {
          users = {
            ${config.modules.users.user} = {
              directories = [
                {
                  directory = ".gnupg";
                  mode = "0700";
                }
              ];
            };
          };
        };
      };
    };
    programs = {
      gnupg = {
        dirmngr = {
          inherit (cfg.gnupg) enable;
        };
        agent = {
          inherit (cfg.gnupg) enable;
          pinentryPackage = agentPinentry;
          # A PIN of a card never goes into the keyring of the desktop, so
          # pinentry offers no box to save it there.
          settings = {
            no-allow-external-cache = "";
          };
        };
      };
    };
    security = {
      pam = {
        services = {
          ${user} = {
            gnupg = {
              inherit (cfg.gnupg) enable;
            };
          };
        };
      };
    };
  };
}
