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
      # The former bind mount created /etc/ssh with mode 0700. When it goes away on a running
      # machine the directory stays that way, sshd can no longer read authorized_keys.d as the
      # user logging in, and every key login fails.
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
        # No bind mount of /etc/ssh: it hides sshd_config, ssh_config, ssh_known_hosts and
        # authorized_keys.d, which NixOS writes to /etc itself. On a fresh install /persist/etc/ssh
        # was empty and sshd found no config on the first boot. hostKeys already keeps the host key
        # in the persist path directly.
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
        # Known vulnerability. See
        # https://security.stackexchange.com/questions/110639/how-exploitable-is-the-recent-useroaming-ssh-vulnerability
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
