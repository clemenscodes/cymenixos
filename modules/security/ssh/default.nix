{
  pkgs,
  lib,
  ...
}: {config, ...}: let
  cfg = config.modules.security;
  sshPort = 22;
  inherit (config.modules.boot.impermanence) persistPath;
in {
  options = {
    modules = {
      security = {
        ssh = {
          enable = lib.mkEnableOption "Enable SSH" // {default = false;};
        };
      };
    };
  };
  config = lib.mkIf (cfg.enable && cfg.ssh.enable) {
    systemd = lib.mkIf config.modules.boot.enable {
      tmpfiles = {
        rules = ["z /etc/ssh 0755 root root - -"];
      };
      user = {
        tmpfiles = {
          rules = ["d %h/.config/ssh 700 - - - -"];
        };
      };
    };
    environment = {
      persistence = lib.mkIf config.modules.boot.enable {
        "${persistPath}" = {
          users = {
            ${config.modules.users.user} = {
              directories = [
                {
                  directory = ".ssh";
                  mode = "0700";
                }
              ];
            };
          };
        };
      };
    };
    networking = {
      firewall = {
        allowedTCPPorts = [sshPort];
      };
    };
    services = {
      openssh = {
        inherit (cfg.ssh) enable;
        ports = [sshPort];
        settings = {
          PermitRootLogin = "prohibit-password";
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
        };
        moduliFile = "${pkgs.runCommand "filterModuliFile" {} ''
          awk '$5 >= 3071' "${config.programs.ssh.package}/etc/ssh/moduli" >"$out"
        ''}";
        hostKeys = [
          {
            comment = "${config.networking.hostName}.local";
            path = "/persist/etc/ssh/ssh_host_ed25519_key";
            rounds = 100;
            type = "ed25519";
          }
        ];
      };
    };
  };
}
