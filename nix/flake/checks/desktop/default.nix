{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    coreutils
    gnugrep
    hyprland
    lib
    procps
    writeShellApplication
    zsh
    ;
  inherit (lib) getExe recursiveUpdate;
  inherit (core) permission process;
  inherit (permission) condition resources;
  inherit (machine_run)
    account_process_probe
    login_program
    report_invocation
    rest_invocation
    retried_step
    session_output_commands
    successor_step
    ;
  report_text = text: report_invocation "[DESKTOP] ${text}";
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
      echo "[DESKTOP] the login shell of alice is $login_shell."
      if [ "$login_shell" != "${zsh}/bin/zsh" ]; then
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
          echo "[DESKTOP] the home of alice has no $home_path."
          exit 1
        fi
        owner=$(stat --format %U "$path")
        if [ "$owner" != alice ]; then
          echo "[DESKTOP] $home_path in the home of alice belongs to $owner."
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
        echo "[DESKTOP] the session of alice has no EDITOR."
        exit 1
      fi
    '';
  };
  absence_program = writeShellApplication {
    name = "service-absence-probe";
    runtimeInputs = [
      coreutils
      procps
    ];
    text = ''
      account_identifier=$(id --user bob)
      service_directory="/run/user/$account_identifier/service"
      if [ ! -e "$service_directory/session_bus/run" ]; then
        echo "[DESKTOP] the session of bob has no session bus."
        exit 1
      fi
      for service_name in ${quoted_list service_names}; do
        if [ -e "$service_directory/$service_name" ]; then
          echo "[DESKTOP] the session of bob has the service $service_name."
          exit 1
        fi
      done
      for program in ${quoted_list service_programs}; do
        if pgrep --uid bob --exact "$program"; then
          echo "[DESKTOP] $program runs for bob."
          exit 1
        fi
      done
    '';
  };
  program_invocation = program: process.invocation (getExe program) [ ];
  service_text = program: "${program} runs in the session of alice";
  absence_text = "the session of bob runs none of the services of alice";
  probe_steps = [
    (retried_step "session" session_probe [ ])
    (successor_step "session_report" (report_text "Hyprland runs for alice") [
      "session"
    ])
    (retried_step "panel" panel_probe [ "session_report" ])
    (successor_step "panel_report" (report_text "the panel of alice runs") [
      "panel"
    ])
    (successor_step "shell" (program_invocation shell_program) [
      "panel_report"
    ])
    (successor_step "shell_report" (report_text "alice logs in to zsh") [
      "shell"
    ])
    (successor_step "home" (program_invocation home_program) [
      "shell_report"
    ])
    (successor_step "home_report"
      (report_text "the roles of alice placed her files as hers")
      [ "home" ]
    )
    (successor_step "editor" (program_invocation editor_program) [
      "home_report"
    ])
    (successor_step "editor_report"
      (report_text "the environment of alice names EDITOR")
      [ "editor" ]
    )
    (retried_step "pipewire" (alice_process_probe "pipewire") [
      "editor_report"
    ])
    (successor_step "pipewire_report" (report_text (service_text "pipewire")) [
      "pipewire"
    ])
    (retried_step "wireplumber" (alice_process_probe "wireplumber") [
      "pipewire_report"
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
  desktop_flavor = recursiveUpdate machine_run.console_flavor {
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
      account_services.adapter = "turnstile";
    };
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
      };
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = [ alice_grant ];
      };
      realtime_priority.adapter = "rtkit";
    };
    display.manager = {
      adapter = "greetd";
      adapters.greetd.initial_session = {
        account = "alice";
        command = session_command;
      };
    };
  };
  alice_preferences = {
    applications = {
      associations.adapter = "xdg_mime";
      terminal.adapter = "kitty";
      text.editors = {
        default_editor = "neovim";
        neovim = {
          adapter = "neovim";
          adapters.neovim.configuration_directory = "${./foreign_code/neovim}";
        };
      };
      files = {
        manager.adapter = "yazi";
        directories.adapter = "xdg_user_dirs";
      };
      media = {
        player.adapter = "mpv";
        music.server.adapter = "mpd";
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
        panel.adapter = "quickshell";
        notifications.adapter = "swaync";
      };
    };
  };
  machine = platform.machine {
    system = recursiveUpdate machine_run.system {
      users.accounts = {
        alice = { };
        bob = { };
      };
    };
    flavors = {
      default_flavor = "desktop";
      desktop = desktop_flavor;
    };
    preferences.alice = alice_preferences;
  };
in
machine_run.gate {
  name = "desktop";
  inherit machine;
  boot_source = "kernel";
  report_tag = "DESKTOP";
  success_report = "\\[DESKTOP\\] ${absence_text}";
  memory = "2048";
  display_arguments = "-vga none -device virtio-vga";
  error_reports = [
    "error: check_children"
    "error: authentication error"
    "unable to start greeter"
  ];
  error_commands = session_output_commands "DESKTOP" session_log;
  success_commands = ''
    echo "[DESKTOP] alice logs in to zsh, her roles placed her files as hers," \
      "her environment names EDITOR, Hyprland runs her panel, her session" \
      "runs her services, and the session of bob runs none of them."
  '';
}
