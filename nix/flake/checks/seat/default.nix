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
    hyprland
    lib
    procps
    replaceVars
    writeShellApplication
    ;
  inherit (core) permission process;
  inherit (permission) resources;
  inherit (machine_run)
    report_invocation
    rest_invocation
    session_output_commands
    successor_step
    ;
  marker_path = "/tmp/cymenixos-hyprland";
  hyprland_report = report_invocation "probe: hyprland running for alice";
  seat_text = "probe: graphics of alice open in seatd, no elogind";
  seat_report = report_invocation seat_text;
  alice_grants = [
    (permission.grant resources.seat [ "use" ] { })
    (permission.grant resources.graphics [ "use" ] { })
  ];
  seat_probe = writeShellApplication {
    name = "seat-probe";
    runtimeInputs = [
      coreutils
      procps
    ];
    text = ''
      if pgrep elogind; then
        exit 1
      fi
      pgrep --uid alice Hyprland
      seat_process=$(pgrep --exact seatd)
      for descriptor in "/proc/$seat_process/fd"/*; do
        device=$(readlink "$descriptor")
        if [[ "$device" == /dev/dri/card* ]]; then
          exit 0
        fi
      done
      exit 1
    '';
  };
  seat_invocation = process.invocation "${seat_probe}/bin/seat-probe" [ ];
  session_log = "/home/alice/session.log";
  hyprland_configuration = replaceVars ../session/foreign_code/hyprland.lua {
    touch = "${coreutils}/bin/touch";
    marker = marker_path;
  };
  session_command = concatStringsSep " " [
    "env LIBGL_ALWAYS_SOFTWARE=1"
    "${hyprland}/bin/Hyprland --config ${hyprland_configuration}"
    "> ${session_log} 2>&1"
  ];
  marker_test = process.invocation "${coreutils}/bin/test" [
    "-e"
    marker_path
  ];
  probe_steps = [
    (process.step "hyprland" marker_test {
      retry = {
        interval.milliseconds = 250;
        time_bound.milliseconds = 15000;
      };
    })
    (successor_step "hyprland_report" hyprland_report [ "hyprland" ])
    (successor_step "seat" seat_invocation [ "hyprland_report" ])
    (successor_step "seat_report" seat_report [ "seat" ])
  ];
  desktop = lib.recursiveUpdate machine_run.console_flavor {
    hardware.graphics.virtio.adapter = "mesa";
    session = {
      seat.adapter = "seatd";
      account_services.adapter = "turnstile";
    };
    services = {
      message_bus.adapter = "dbus";
      programs.seat_probe = {
        adapter = "plan";
        output = "console";
        steps = probe_steps;
        handoff = rest_invocation;
        rescue = rest_invocation;
      };
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = alice_grants;
      };
    };
    display.manager = {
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
  machine = platform.machine {
    system = lib.recursiveUpdate machine_run.system {
      users.accounts.alice = { };
    };
    flavors = {
      default_flavor = "desktop";
      inherit desktop;
    };
  };
in
machine_run.gate {
  name = "seat";
  inherit machine;
  boot_source = "kernel";
  report_tag = "seat";
  error_reports = [
    "error: check_children"
    "error: authentication error"
    "unable to start greeter"
  ];
  success_report = seat_text;
  memory = "2048";
  display_arguments = "-vga none -device virtio-vga";
  error_commands = session_output_commands "seat" session_log;
}
