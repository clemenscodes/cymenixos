{
  core,
  emulation,
  packages,
  platform,
}:
let
  preferences = packages.callPackage ./probes/preferences {
    inherit core emulation;
  };
  inherit (builtins) concatStringsSep head;
  inherit (packages)
    coreutils
    dbus
    dconf
    dejavu_fonts
    findutils
    fontconfig
    gnugrep
    lib
    polkit
    procps
    runit
    util-linux
    xdpyinfo
    xwayland
    writeShellApplication
    ;
  inherit (platform.packages) hyprland;
  inherit (lib) getExe last recursiveUpdate;
  inherit (core) permission process;
  inherit (permission) condition resources;
  inherit (emulation)
    login_program
    session_output_commands
    ;
  service_programs = [
    "pipewire"
    "wireplumber"
    "mpd"
    "gpg-agent"
  ];
  service_names = [
    "pipewire"
    "wireplumber"
    "pipewire_pulse"
    "mpd"
    "mpd_mpris"
    "gpg_agent"
    "quickshell"
  ];
  quoted_text = text: "\"${text}\"";
  quoted_list = texts: concatStringsSep " " (map quoted_text texts);
  absence_program = writeShellApplication {
    name = "service-absence-probe";
    runtimeInputs = [
      coreutils
      polkit.bin
      procps
    ];
    text = ''
      account_identifier=$(id --user bob)
      service_directory="/run/user/$account_identifier/service"
      if [ ! -e "$service_directory/session_bus/run" ]; then
        echo "probe: session bus missing for bob"
        exit 1
      fi
      for service_name in ${quoted_list service_names}; do
        if [ -e "$service_directory/$service_name" ]; then
          echo "probe: service $service_name present for bob"
          exit 1
        fi
      done
      for program in ${quoted_list service_programs}; do
        if pgrep --uid bob --exact "$program"; then
          echo "probe: $program running for bob"
          exit 1
        fi
      done
      bus_process=$(pgrep --uid bob --exact --oldest dbus-daemon)
      realtime_action=org.freedesktop.RealtimeKit1.acquire-real-time
      if pkcheck --action-id "$realtime_action" --process "$bus_process"
      then
        echo "probe: realtime scheduling allowed for bob"
        exit 1
      else
        authorization_status=$?
      fi
      if [ "$authorization_status" != 1 ]; then
        echo "probe: pkcheck status $authorization_status"
        exit 1
      fi
    '';
  };
  encoder_program = writeShellApplication {
    name = "encoder-probe";
    runtimeInputs = [
      coreutils
      gnugrep
    ];
    text = ''
      encoder_report="Found H.264 encoder"
      if ! grep --quiet --fixed-strings "$encoder_report" \
        /var/log/sunshine/current; then
        echo "probe: no encoder for sunshine yet"
        exit 1
      fi
    '';
  };
  keymap_program = writeShellApplication {
    name = "keymap-probe";
    runtimeInputs = [
      coreutils
      findutils
      gnugrep
      procps
      util-linux
      xdpyinfo
    ];
    text = ''
      if ! pgrep --quiet --uid alice --exact Xwayland; then
        display_socket=$(find /tmp/.X11-unix -name "X*" -type s | head --lines 1)
        if [ -z "$display_socket" ]; then
          echo "probe: no display of X11 for alice yet"
          exit 1
        fi
        account_identifier=$(id --user alice)
        setpriv --reuid=alice --regid=alice --init-groups \
          env DISPLAY=":''${display_socket##*/X}" XDG_RUNTIME_DIR="/run/user/$account_identifier" \
          timeout 60 xdpyinfo > /dev/null
        echo "probe: no Xwayland of alice yet"
        exit 1
      fi
      if grep --quiet --fixed-strings "keymap compiler" ${session_log}; then
        echo "probe: the keymap compiler of Xwayland reported a warning"
        exit 1
      fi
    '';
  };
  font_program = writeShellApplication {
    name = "font-probe";
    runtimeInputs = [
      coreutils
      fontconfig.bin
      gnugrep
    ];
    text = ''
      font_file=/usr/share/fonts/truetype/DejaVuSans.ttf
      font_files=$(fc-list --format '%{file}\n')
      if ! grep --quiet --line-regexp --fixed-strings "$font_file" \
        <<< "$font_files"; then
        echo "probe: $font_file missing in fc-list"
        exit 1
      fi
    '';
  };
  restart_record = "/run/account-services-restart";
  restart_program = writeShellApplication {
    name = "account-services-restart-probe";
    runtimeInputs = [
      coreutils
      procps
      runit
      util-linux
    ];
    text = ''
      pgrep --uid alice --exact dbus-daemon > ${restart_record}
      sv -w 300 restart /run/runit/service/account_services_alice
      if [ "$(pgrep --uid alice --exact dbus-daemon)" != "$(cat ${restart_record})" ]; then
        echo "probe: the restart of the supervision of alice restarted her session bus"
        exit 1
      fi
      account_identifier=$(id --user alice)
      setpriv --reuid=alice --regid=alice --init-groups \
        sv -w 300 restart "/run/user/$account_identifier/service/session_bus"
    '';
  };
  recovery_program = writeShellApplication {
    name = "account-services-recovery-probe";
    runtimeInputs = [
      coreutils
      dbus
      dconf
      gnugrep
      procps
      util-linux
    ];
    text = ''
      bus_process=$(pgrep --uid alice --exact dbus-daemon)
      if [ "$bus_process" = "$(cat ${restart_record})" ]; then
        echo "probe: session bus of alice not restarted yet"
        exit 1
      fi
      for program in pipewire gpg-agent; do
        if ! pgrep --quiet --uid alice --exact "$program"; then
          echo "probe: $program of alice not back yet"
          exit 1
        fi
      done
      account_identifier=$(id --user alice)
      bus_address="unix:path=/run/user/$account_identifier/bus"
      setpriv --reuid=alice --regid=alice --init-groups \
        env HOME=/home/alice DBUS_SESSION_BUS_ADDRESS="$bus_address" \
        dconf write /org/cymenixos/probe "'probe'"
      notification_owner=$(setpriv --reuid=alice --regid=alice --init-groups \
        env HOME=/home/alice DBUS_SESSION_BUS_ADDRESS="$bus_address" \
        dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.NameHasOwner string:org.freedesktop.Notifications)
      if ! grep --quiet "boolean true" <<< "$notification_owner"; then
        echo "probe: no panel serves the notifications on the new session bus of alice"
        exit 1
      fi
      settings_process=$(pgrep --uid alice --exact --newest dconf-service)
      if ! tr '\0' '\n' < "/proc/$settings_process/environ" |
        grep --quiet "^WAYLAND_DISPLAY="; then
        echo "probe: the new session bus of alice lacks the display"
        kill "$settings_process"
        exit 1
      fi
    '';
  };
  program_invocation = program: process.invocation (getExe program) [ ];
  recovery_text =
    "services of alice retained through a restart of their supervision,"
    + " the display on a new session bus";
  scenario_probe = name: expectation: program: repetition: {
    inherit name expectation repetition;
    readiness = false;
    invocation = program_invocation program;
  };
  clock_program = writeShellApplication {
    name = "clock-state-probe";
    runtimeInputs = [
      coreutils
      packages.runit
    ];
    text = ''
      state=$(stat --format '%U %a' /var/lib/chrony)
      if [ "$state" != "chrony 750" ]; then
        echo "the state of chrony belongs to $state"
        exit 1
      fi
      SVDIR=/run/runit/service sv -w 60 check chrony
    '';
  };
  control_program = writeShellApplication {
    name = "service-control-probe";
    text = ''
      service_status=$(/usr/bin/sv status machine_probe)
      if [[ "$service_status" != run:* ]]; then
        echo "probe: sv states $service_status"
        exit 1
      fi
    '';
  };
  scenario_probes = [
    (scenario_probe "control" "sv states a service of the machine by its name"
      control_program
      false
    )
    (scenario_probe "clock" "chrony runs and owns its persisted state" clock_program
      false
    )
    (scenario_probe "absence" "services of alice and realtime absent for bob"
      absence_program
      true
    )
    (scenario_probe "fonts" "fonts of /usr/share/fonts listed" font_program false)
    (scenario_probe "restart" "supervision of the services of alice restarted"
      restart_program
      false
    )
    (scenario_probe "recovery" recovery_text recovery_program true)
    (scenario_probe "keymap"
      "Xwayland of alice compiles her keymap without a warning"
      keymap_program
      true
    )
    (scenario_probe "encoder"
      "sunshine captures the display through an encoder of H.264"
      encoder_program
      true
    )
  ];
  session_log = "/home/alice/session.log";
  session_program = writeShellApplication {
    name = "gate-session";
    text = ''
      LIBGL_ALWAYS_SOFTWARE=1 exec ${hyprland}/bin/Hyprland > ${session_log} 2>&1
    '';
  };
  session_command = "${session_program}/bin/gate-session";
  alice_grant = permission.grant resources.graphics [ "use" ] {
    condition = condition.presence;
  };
  realtime_grant = permission.grant resources.realtime_scheduling [ "use" ] { };
  reboot_grant = permission.grant resources.power [ "reboot" ] {
    condition = condition.presence;
  };
  bob_ledger = "/run/login-probe-failures";
  bob_login_program = login_program "bob" "tty3";
  bob_records = [
    {
      invocation = head bob_login_program.invocations;
      expectation = "login service on the bus";
      retry_bound = emulation.probe_retry_bound;
    }
    {
      invocation = last bob_login_program.invocations;
      expectation = "sessions of the login service listed before bob logs in";
      retry_bound = 0;
    }
  ];
  bob_step =
    stated:
    emulation.probe_step {
      ledger = bob_ledger;
      inherit (stated) invocation expectation retry_bound;
    };
  bob_login = bob_login_program // {
    invocations = map bob_step bob_records ++ [
      (emulation.probe_summary bob_ledger)
    ];
  };
  desktop_flavor = recursiveUpdate emulation.console_flavor {
    base.userland.programs = [
      dejavu_fonts.minimal
      dconf
      xwayland
    ];
    hardware.graphics.virtio.adapter = "mesa";
    audio.server.adapter = "pipewire";
    appearance = {
      theme.adapter = "catppuccin";
      fonts = {
        adapter = "fontconfig";
        text.adapter = "iosevka_nerd_font";
        monospace.adapter = "iosevka_nerd_font";
        symbols.adapter = "noto_color_emoji";
      };
    };
    input.keyboard = {
      adapter = "xkb";
      layout = "us";
      options = [ "ctrl:nocaps" ];
    };
    session = {
      login.adapter = "elogind";
      account_services.adapter = "runit";
    };
    network = {
      remote.desktop.adapter = [ "sunshine" ];
      time.synchronization.adapter = "chrony";
    };
    services = {
      message_bus.adapter = "dbus";
      programs = {
        inherit bob_login;
        preferences_probe = preferences.program;
      };
    };
    security = {
      secrets.adapter = [ "sops" ];
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = [
          alice_grant
          realtime_grant
          reboot_grant
        ];
        service_accounts.sunshine.acknowledgement =
          permission.acknowledgement.machine_authority;
      };
      realtime_priority.adapter = "rtkit";
    };
    display = {
      sessions.hyprland = {
        adapter = "hyprland";
        adapters.hyprland.command = session_command;
      };
      fonts = {
        adapter = "fontconfig";
        families = {
          monospace = "Iosevka Nerd Font Mono";
          sans_serif = "Iosevka Nerd Font";
          serif = "Iosevka Nerd Font";
        };
        replacement = {
          family = "Iosevka Nerd Font";
          families = [ "system-ui" ];
        };
      };
      manager = {
        adapter = "greetd";
        automatic_login = {
          account = "alice";
          session = "hyprland";
        };
      };
    };
  };
  alice_preferences = {
    applications = {
      development.version_control.forges = {
        adapter = [ "gh" ];
        adapters.gh.token = ./secret_source.yaml;
      };
      associations.adapter = "xdg_mime";
      terminal = {
        adapter = [ "kitty" ];
        adapters.kitty.remote_control.socket = preferences.socket;
      };
      text.editors = {
        adapter = [ "neovim" ];
        default_editor = "neovim";
        adapters.neovim.configuration_directory = "${./foreign_code/neovim}";
      };
      files = {
        manager.adapter = [ "yazi" ];
        directories.adapter = "xdg_user_dirs";
      };
      media = {
        player = {
          adapter = [ "mpv" ];
          adapters.mpv.bindings.h = "seek -5";
        };
        music.server.adapter = [ "mpd" ];
      };
      keys.agent.adapter = [ "gnupg" ];
    };
    session = {
      audio.adapter = "pipewire";
      shell = {
        adapter = "zsh";
        prompt.adapter = "starship";
      };
      desktop = {
        adapter = "hyprland";
        panel.adapter = [ "quickshell" ];
      };
    };
  };
  environment_sockets = {
    machine = "unix:/tmp/carol-machine";
  };
  carol_terminal = socket: {
    adapter = [ "kitty" ];
    adapters.kitty.remote_control = { inherit socket; };
  };
  package_store_grant = permission.grant resources.package_store [ "use" ] { };
  entire_disk_pool = {
    adapter = "entire_disk";
    disks = [ "system" ];
    partitions.root = {
      position = 1;
      subpool = {
        adapter = "lvm";
        name = "system";
        volumes = {
          boot = {
            size = "2G";
            filesystem = {
              adapter = "vfat";
              mount_point = "/boot";
            };
          };
          vault = {
            size = "90%";
            subpool = {
              adapter = "zfs";
              name = "vault";
              adapters.zfs.properties.file_system = {
                acltype = "posixacl";
                atime = "off";
                xattr = "sa";
              };
              volumes = {
                root.filesystem = {
                  adapter = "zfs";
                  adapters.zfs.lifetime = "start";
                };
                nix.filesystem = {
                  adapter = "zfs";
                  mount_point = "/nix";
                };
                persist.filesystem = {
                  adapter = "zfs";
                  mount_point = "/persist";
                };
              };
            };
          };
        };
      };
    };
  };
  persistence = {
    adapter = "bind_mount";
    directories = [
      {
        mode = "0755";
        path = "/usr/lib";
      }
      {
        mode = "0755";
        path = "/var/lib/menu du café";
      }
    ];
    files = [ { path = "/var/lib/cymenixos/packages.json"; } ];
    location = {
      pool = "system";
      partition = "root";
      volume = "persist";
    };
  };
  machine_system =
    let
      stated_system = recursiveUpdate emulation.system {
        users.accounts = {
          alice = { };
          bob = { };
          carol = { };
        };
        users.adapters.account_database.accounts.alice.password = ./secret_source.yaml;
        hardware.disks.system = {
          serial = "cymenixos-machine";
          bus = "virtio";
        };
        startup.bootloader.adapters.grub_libreboot.files.mount_point = "/boot";
      };
    in
    stated_system
    // {
      storage = removeAttrs stated_system.storage [ "shares" ] // {
        pools = stated_system.storage.pools // {
          system = entire_disk_pool;
        };
        disks.adapter = "device";
        root = {
          pool = "system";
          partition = "root";
          volume = "root";
        };
        inherit persistence;
      };
    };
  machine_configuration = flavor: {
    system = machine_system;
    flavors = {
      default_flavor = "desktop";
      desktop = recursiveUpdate flavor {
        package_store.adapter = "nix";
        security.authorization.accounts.carol.grants = [ package_store_grant ];
      };
    };
    preferences = {
      alice = alice_preferences;
      carol.applications.terminal = carol_terminal environment_sockets.machine;
    };
  };
  inherit
    (emulation.secret_replacement {
      configuration = machine_configuration desktop_flavor;
    })
    replacement
    ;
  flavored_machine =
    flavor: platform.machine (replacement (machine_configuration flavor));
  environment = packages.callPackage ./probes/environment {
    inherit core emulation platform;
  };
  login_machine = flavored_machine desktop_flavor;
  login_interface =
    (emulation.machine_outcome login_machine)
    .interfaces."flavors.desktop.session.login";
  session = packages.callPackage ./probes/session {
    inherit core emulation platform;
    suspension_program = login_interface.actions.suspension;
  };
  probed_flavor = recursiveUpdate desktop_flavor {
    services.programs = {
      session_probe = session.program;
      environment_probe = environment.program;
    };
  };
  checks = emulation.machine_check {
    configuration = machine_configuration probed_flavor;
    scenario = {
      probes = scenario_probes;
      services = [
        {
          name = "preferences";
          inherit (preferences) ledger records;
        }
        {
          name = "session";
          inherit (session) ledger records;
        }
        {
          name = "environment";
          inherit (environment) ledger records;
        }
        {
          name = "login of bob";
          ledger = bob_ledger;
          records = bob_records;
        }
      ];
      report_tag = "machine";
      error_commands = session_output_commands "machine" session_log;
      error_reports = [
        "error: check_children"
        "error: authentication error"
        "unable to start greeter"
      ];
    };
  };
in
checks.machine
