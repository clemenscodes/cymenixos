{lib, ...}: {
  config,
  pkgs,
  ...
}: let
  cfg = config.modules.disk.health;
  zpool = config.modules.disk.zpool;

  notify = pkgs.writeShellApplication {
    name = "disk-health-notify";
    runtimeInputs = [pkgs.libnotify pkgs.util-linux pkgs.coreutils];
    text = ''
      title=''${1:-Disk health alert}
      body=''${2:-}
      urgency=''${3:-critical}

      logger -t disk-health -p daemon.warning "[$urgency] $title: $body" || true

      shopt -s nullglob
      for rundir in /run/user/*; do
        [ -S "$rundir/bus" ] || continue
        uid=$(basename "$rundir")
        user=$(id -nu "$uid" 2>/dev/null) || continue
        runuser -u "$user" -- env \
          DBUS_SESSION_BUS_ADDRESS="unix:path=$rundir/bus" \
          XDG_RUNTIME_DIR="$rundir" \
          notify-send -u "$urgency" -a disk-health -i drive-harddisk \
          "$title" "$body" 2>/dev/null || true
      done
    '';
  };

  poolCheck = pkgs.writeShellApplication {
    name = "zpool-health-check";
    runtimeInputs = [zpool.zfsPackage notify pkgs.gnugrep pkgs.coreutils];
    text = ''
      pool=''${1:?usage: zpool-health-check POOL}

      if ! zpool list -H -o name "$pool" >/dev/null 2>&1; then
        disk-health-notify "ZFS pool $pool is MISSING" "The pool is not imported." critical
        exit 0
      fi

      xout=$(zpool status -x "$pool" 2>&1 || true)
      case "$xout" in
        *"is healthy"*) ;;
        *)
          disk-health-notify "ZFS pool $pool needs attention" "$(zpool status "$pool")" critical
          exit 0
          ;;
      esac

      errline=$(zpool status "$pool" | grep -E '^[[:space:]]*errors:' || true)
      case "$errline" in
        ""|*"No known data errors"*) ;;
        *)
          disk-health-notify "ZFS pool $pool data errors" "$(zpool status "$pool")" critical
          ;;
      esac
    '';
  };

  smartHandler = pkgs.writeShellApplication {
    name = "smartd-health-notify";
    runtimeInputs = [notify];
    text = ''
      disk-health-notify \
        "SMART warning: ''${SMARTD_DEVICESTRING:-disk} (''${SMARTD_FAILTYPE:-failure})" \
        "''${SMARTD_MESSAGE:-A SMART self-check reported a problem.}" \
        critical
    '';
  };
in {
  options = {
    modules = {
      disk = {
        health = {
          enable =
            lib.mkEnableOption "Disk health monitoring (SMART + ZFS pool watch) with desktop alerts";
          smart = {
            enable =
              lib.mkEnableOption "smartd SMART monitoring of physical disks";
          };
          poolWatch = {
            enable =
              lib.mkEnableOption "Periodic ZFS pool health poll with desktop alerts";
            interval = lib.mkOption {
              type = lib.types.str;
              default = "*:0/15";
              description = "Systemd calendar expression for how often to poll pool health";
            };
          };
        };
      };
    };
  };

  config = lib.mkIf (config.modules.enable && cfg.enable) (lib.mkMerge [
    (lib.mkIf cfg.smart.enable {
      services.smartd = {
        enable = true;
        autodetect = true;
        defaults.monitored = "-a -o on -S on -s (S/../.././02|L/../../6/03) -W 4,50,60 -M exec ${smartHandler}/bin/smartd-health-notify";
      };
    })
    (lib.mkIf (cfg.poolWatch.enable && zpool.enable) {
      systemd = {
        services."zpool-health-${zpool.name}" = {
          description = "Poll ZFS pool \"${zpool.name}\" health";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${poolCheck}/bin/zpool-health-check ${zpool.name}";
          };
        };
        timers."zpool-health-${zpool.name}" = {
          description = "Periodic ZFS pool \"${zpool.name}\" health poll";
          wantedBy = ["timers.target"];
          timerConfig = {
            OnCalendar = cfg.poolWatch.interval;
            Persistent = true;
          };
        };
      };
    })
  ]);
}
