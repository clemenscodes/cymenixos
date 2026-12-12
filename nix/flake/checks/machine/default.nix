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
  inherit (builtins) concatStringsSep;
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
    socat
    util-linux
    xdpyinfo
    xwayland
    writeShellApplication
    ;
  inherit (platform.packages) hyprland;
  inherit (lib) getExe recursiveUpdate;
  inherit (core) permission process;
  inherit (permission) condition resources;
  inherit (emulation)
    account_process_probe
    login_program
    report_invocation
    rest_invocation
    retried_step
    session_output_commands
    successor_step
    ;
  report_text = text: report_invocation "probe: ${text}";
  home_paths = [
    ".config/kitty/kitty.conf"
    ".config/starship.toml"
    ".config/nvim"
    ".config/yazi/yazi.toml"
    ".config/mpv/input.conf"
  ];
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
  process_search = arguments: process.invocation "${procps}/bin/pgrep" arguments;
  alice_process_probe = account_process_probe "alice";
  session_probe = process_search [
    "--uid"
    "alice"
    "Hyprland"
  ];
  panel_probe = process_search [
    "--uid"
    "alice"
    "--full"
    "quickshell.*cymenix"
  ];
  shell_program = writeShellApplication {
    name = "login-shell-probe";
    runtimeInputs = [
      coreutils
      gnugrep
    ];
    text = ''
      account_record=$(grep '^alice:' /etc/passwd)
      login_shell=$(cut --delimiter : --fields 7 <<< "$account_record")
      echo "probe: login shell of alice: $login_shell"
      if [ "$login_shell" != "/usr/bin/zsh" ]; then
        exit 1
      fi
    '';
  };
  home_program = writeShellApplication {
    name = "home-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      for home_path in ${quoted_list home_paths}; do
        path="/home/alice/$home_path"
        if [ ! -e "$path" ]; then
          echo "probe: $home_path missing in home of alice"
          exit 1
        fi
        owner=$(stat --format %U "$path")
        if [ "$owner" != alice ]; then
          echo "probe: $home_path of alice owned by $owner"
          exit 1
        fi
      done
    '';
  };
  editor_program = writeShellApplication {
    name = "editor-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      procps
    ];
    text = ''
      session_process=$(pgrep --uid alice --oldest Hyprland)
      session_environment=$(tr '\0' '\n' < "/proc/$session_process/environ")
      if ! grep --quiet --line-regexp 'EDITOR=nvim' <<< "$session_environment"
      then
        echo "probe: EDITOR missing for alice"
        exit 1
      fi
    '';
  };
  realtime_program = writeShellApplication {
    name = "realtime-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      procps
    ];
    text = ''
      sound_process=$(pgrep --uid alice --exact --oldest pipewire)
      scheduling_classes=$(ps -L --pid "$sound_process" --format cls=)
      if ! grep --quiet --extended-regexp 'FF|RR' <<< "$scheduling_classes"
      then
        echo "probe: no realtime thread in pipewire of alice"
        exit 1
      fi
    '';
  };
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
  remote_desktop_program = writeShellApplication {
    name = "remote-desktop-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      procps
      socat
      util-linux
    ];
    text = ''
      sunshine_process=$(pgrep --uid sunshine --oldest)
      account_identifier=$(id --user alice)
      sound_socket="/run/user/$account_identifier/pulse/native"
      sound_server="PULSE_SERVER=unix:$sound_socket"
      sunshine_environment=$(tr '\0' '\n' < "/proc/$sunshine_process/environ")
      if ! grep --quiet --line-regexp --fixed-strings "$sound_server" \
        <<< "$sunshine_environment"; then
        echo "probe: sound socket of alice missing for sunshine"
        exit 1
      fi
      while IFS= read -r session_variable; do
        variable_name=''${session_variable%%=*}
        if ! grep --quiet "^$variable_name=" <<< "$sunshine_environment"; then
          echo "probe: $variable_name missing for sunshine"
          exit 1
        fi
      done < /etc/environment
      encoder_report="Found H.264 encoder"
      if ! grep --quiet --fixed-strings "$encoder_report" \
        /var/log/sunshine/current; then
        echo "probe: no encoder for sunshine yet"
        exit 1
      fi
      setpriv --reuid=sunshine --regid=sunshine --init-groups \
        socat -u OPEN:/dev/null "UNIX-CONNECT:$sound_socket"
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
          timeout 10 xdpyinfo > /dev/null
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
      if [ -d /var/cache/fontconfig ]; then
        scanned_caches=$(find /var/cache/fontconfig -type f -name '*.cache-*')
        if [ -n "$scanned_caches" ]; then
          echo "probe: fonts scanned into $scanned_caches"
          exit 1
        fi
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
      sv -w 15 restart /run/runit/service/account_services_alice
      if [ "$(pgrep --uid alice --exact dbus-daemon)" != "$(cat ${restart_record})" ]; then
        echo "probe: the restart of the supervision of alice restarted her session bus"
        exit 1
      fi
      account_identifier=$(id --user alice)
      setpriv --reuid=alice --regid=alice --init-groups \
        sv -w 15 restart "/run/user/$account_identifier/service/session_bus"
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
        env DBUS_SESSION_BUS_ADDRESS="$bus_address" \
        dconf write /org/cymenixos/probe "'probe'"
      notification_owner=$(setpriv --reuid=alice --regid=alice --init-groups \
        env DBUS_SESSION_BUS_ADDRESS="$bus_address" \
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
    "services of alice kept through a restart of their supervision,"
    + " the display on a new session bus";
  service_text = program: "${program} running for alice";
  absence_text = "services of alice and realtime absent for bob";
  remote_desktop_text = "sunshine running, sound socket of alice open";
  font_text = "fonts of /usr/share/fonts listed from generation cache";
  keymap_text = "Xwayland of alice compiles her keymap without a warning";
  probe_steps = [
    (retried_step "session" session_probe [ ])
    (successor_step "session_report" (report_text "hyprland running for alice") [
      "session"
    ])
    (retried_step "panel" panel_probe [ "session_report" ])
    (successor_step "panel_report" (report_text "panel running for alice") [
      "panel"
    ])
    (successor_step "shell" (program_invocation shell_program) [
      "panel_report"
    ])
    (successor_step "shell_report" (report_text "login shell zsh for alice") [
      "shell"
    ])
    (successor_step "home" (program_invocation home_program) [
      "shell_report"
    ])
    (successor_step "home_report" (report_text "role files of alice owned by alice")
      [ "home" ]
    )
    (successor_step "editor" (program_invocation editor_program) [
      "home_report"
    ])
    (successor_step "editor_report" (report_text "EDITOR set for alice") [
      "editor"
    ])
    (retried_step "pipewire" (alice_process_probe "pipewire") [
      "editor_report"
    ])
    (successor_step "pipewire_report" (report_text (service_text "pipewire")) [
      "pipewire"
    ])
    (retried_step "realtime" (program_invocation realtime_program) [
      "pipewire_report"
    ])
    (successor_step "realtime_report" (report_text "pipewire of alice in realtime")
      [ "realtime" ]
    )
    (retried_step "wireplumber" (alice_process_probe "wireplumber") [
      "realtime_report"
    ])
    (successor_step "wireplumber_report" (report_text (
      service_text "wireplumber"
    )) [ "wireplumber" ])
    (retried_step "mpd" (alice_process_probe "mpd") [ "wireplumber_report" ])
    (successor_step "mpd_report" (report_text (service_text "mpd")) [ "mpd" ])
    (retried_step "gpg_agent" (alice_process_probe "gpg-agent") [
      "mpd_report"
    ])
    (successor_step "gpg_agent_report" (report_text (service_text "gpg-agent")) [
      "gpg_agent"
    ])
    (retried_step "bus" (account_process_probe "bob" "dbus-daemon") [
      "gpg_agent_report"
    ])
    (successor_step "absence" (program_invocation absence_program) [ "bus" ])
    (successor_step "absence_report" (report_text absence_text) [ "absence" ])
    (successor_step "font" (program_invocation font_program) [
      "absence_report"
    ])
    (successor_step "font_report" (report_text font_text) [ "font" ])
    (successor_step "restart" (program_invocation restart_program) [
      "font_report"
    ])
    (retried_step "recovery" (program_invocation recovery_program) [ "restart" ])
    (successor_step "recovery_report" (report_text recovery_text) [ "recovery" ])
    (retried_step "keymap" (program_invocation keymap_program) [
      "recovery_report"
    ])
    (successor_step "keymap_report" (report_text keymap_text) [ "keymap" ])
    (retried_step "remote_desktop" (program_invocation remote_desktop_program) [
      "keymap_report"
    ])
    (successor_step "remote_desktop_report" (report_text remote_desktop_text) [
      "remote_desktop"
    ])
  ];
  session_log = "/home/alice/session.log";
  session_command = concatStringsSep " " [
    "env LIBGL_ALWAYS_SOFTWARE=1"
    "${hyprland}/bin/Hyprland"
    "> ${session_log} 2>&1"
  ];
  alice_grant = permission.grant resources.graphics [ "use" ] {
    condition = condition.presence;
  };
  realtime_grant = permission.grant resources.realtime_scheduling [ "use" ] { };
  reboot_grant = permission.grant resources.power [ "reboot" ] {
    condition = condition.presence;
  };
  desktop_flavor = recursiveUpdate emulation.console_flavor {
    base.hierarchy.programs = [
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
    network.remote.desktop.adapter = "sunshine";
    services = {
      message_bus.adapter = "dbus";
      programs = {
        desktop_probe = {
          adapter = "plan";
          output = "console";
          steps = probe_steps;
          handoff = rest_invocation;
          rescue = rest_invocation;
        };
        bob_login = login_program "bob" "tty3";
        preferences_probe = preferences.program;
      };
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = [
          alice_grant
          realtime_grant
          reboot_grant
        ];
        service_identities.sunshine.acknowledgement =
          permission.acknowledgement.machine_authority;
      };
      realtime_priority.adapter = "rtkit";
    };
    display = {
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
          session = {
            desktop_entry = "hyprland.desktop";
            command = session_command;
          };
        };
      };
    };
  };
  alice_preferences = {
    applications = {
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
      keys.agent.adapter = "gnupg";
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
    account = "unix:/tmp/carol-account";
  };
  carol_terminal = socket: {
    adapter = [ "kitty" ];
    adapters.kitty.remote_control = { inherit socket; };
  };
  package_store_grant = permission.grant resources.package_store [ "use" ] { };
  store_share = recursiveUpdate emulation.store_share {
    adapters.erofs.writes = "memory";
  };
  machine_configuration = flavor: {
    system = recursiveUpdate emulation.system {
      users.accounts = {
        alice = { };
        bob = { };
        carol = { };
      };
      storage.shares.store = store_share;
    };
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
  flavored_machine = flavor: platform.machine (machine_configuration flavor);
  carol_account = platform.account {
    machine = machine_configuration desktop_flavor;
    configuration = {
      authority = core.authority.account "carol";
      preferences.carol.applications = {
        terminal = carol_terminal environment_sockets.account;
        text.search.adapter = [ "ripgrep" ];
        keys.agent.adapter = "gnupg";
      };
    };
  };
  environment = packages.callPackage ./probes/environment {
    inherit core emulation platform;
    account_home = carol_account.homes.desktop;
  };
  login_machine = flavored_machine desktop_flavor;
  login_interface =
    (emulation.machine_outcome login_machine)
    .interfaces."flavors.desktop.session.login";
  session = packages.callPackage ./probes/session {
    inherit core emulation platform;
    suspension_program = login_interface.actions.suspension;
  };
  machine = flavored_machine (
    recursiveUpdate desktop_flavor {
      services.programs = {
        session_probe = session.program;
        environment_probe = environment.program;
      };
    }
  );
  gate = emulation.gate {
    name = "machine";
    prerequisite_reports =
      preferences.reports ++ session.reports ++ environment.reports;
    inherit machine;
    boot_source = "kernel";
    report_tag = "machine";
    memory = "2048";
    display_arguments = "-vga none -device virtio-vga";
    error_commands = session_output_commands "machine" session_log;
    success_report = "probe: ${remote_desktop_text}";
    error_reports = [
      "error: check_children"
      "error: authentication error"
      "unable to start greeter"
    ];
  };
in
gate // { inherit (machine) generation; }
