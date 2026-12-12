{ cymenixos, platform, ... }:
let
  inherit (builtins)
    filter
    head
    isList
    match
    readFile
    replaceStrings
    split
    ;
  inherit (cymenixos.packages)
    brightnessctl
    lib
    libnotify
    playerctl
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe;
  inherit (cymenixos)
    contribution
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  lock_node = idle: {
    screen.adapter = "hyprlock";
    idle = {
      adapter = "hypridle";
    }
    // idle;
  };
  desktop = idle: {
    adapter = "hyprland";
    lock = lock_node idle;
  };
  idle_instance =
    flavor:
    fixture.instance {
      scope = "session";
      key = "desktop.lock.idle";
      inherit flavor;
    };
  timer = idle: idle_instance (fixture.desktop_flavor (desktop idle));
  values = idle: path: contribution.values path (timer idle).contributions;
  entry_path = entry: entry.path;
  service_name = service: service.name;
  inherit (fixture) program_name;
  error_variant = stated_error: stated_error.variant;
  error_variants = flavor: map error_variant (idle_instance flavor).errors;
  timeout_errors =
    seconds:
    error_variants (
      fixture.desktop_flavor (desktop {
        timeout = { inherit seconds; };
      })
    );
  configuration_source = idle: (head (values idle [ "files" ])).source;
  template = readFile ../foreign_code/hypridle.conf;
  placeholders = [
    "@session_lock@"
    "@hyprlock@"
    "@notify_send@"
    "@brightnessctl@"
    "@dimming_warning@"
    "@dimming@"
    "@lock_warning@"
    "@lock@"
    "@display_off@"
    "@suspension@"
    "@suspension_time@"
  ];
  suspension_program =
    suspension:
    writeShellApplication {
      name = "suspension";
      runtimeInputs = [ playerctl ];
      text = ''
        player_states=$(playerctl --all-players status 2> /dev/null || true)
        if [[ "$player_states" != *Playing* ]]; then
          exec ${suspension}
        fi
      '';
    };
  configuration_text =
    idle:
    let
      assembly = fixture.machine {
        flavor = fixture.desktop_flavor (desktop idle);
      };
      inherit (assembly.outcome) interfaces;
      inherit (interfaces."flavors.console.session.login") actions;
      screen_path = "preferences.alice.flavors.console.session.desktop.lock.screen";
      screen = interfaces.${screen_path};
      timeout = idle.timeout.seconds;
      replacements = [
        actions.lock
        screen.command
        "${libnotify}/bin/notify-send"
        "${brightnessctl}/bin/brightnessctl"
        (toString (timeout / 2 - 30))
        (toString (timeout / 2 - 10))
        (toString (timeout - 30))
        (toString timeout)
        (toString (timeout + 30))
        (getExe (suspension_program actions.suspension))
        (toString (timeout * 2))
      ];
    in
    replaceStrings placeholders replacements template;
  timeouts =
    idle:
    let
      lines = split "\n" (configuration_text idle);
      timeout_match =
        line: if isList line then null else match "  timeout=([0-9]+)" line;
      timeout_presence = timeout_value: timeout_value != null;
      captures = filter timeout_presence (map timeout_match lines);
    in
    map head captures;
  timeout_idle.timeout.seconds = 600;
  screenless_desktop = {
    adapter = "hyprland";
    lock.idle.adapter = "hypridle";
  };
  idle_flavor = fixture.desktop_flavor (desktop { });
  actionless_flavor = idle_flavor // {
    session = idle_flavor.session // {
      login.adapter = "agetty";
    };
  };
in
[
  {
    name = "hypridle places its configuration in the home";
    outcome = map entry_path (values { } [ "files" ]);
    expectation = [ ".config/hypr/hypridle.conf" ];
  }
  {
    name = "hypridle installs its program";
    outcome = map program_name (values { } [ "programs" ]);
    expectation = [ "hypridle" ];
  }
  {
    name = "hypridle runs once, as a service of the graphical session of alice";
    outcome = map service_name (
      values { } [
        "session"
        "services"
        "graphical_session"
      ]
    );
    expectation = [ "hypridle" ];
  }
  {
    name = "hypridle adds no start command to the desktop";
    outcome = values { } [ "start_commands" ];
    expectation = [ ];
  }
  {
    name = "a timeout of hypridle under 62 seconds is an error of the adapter for every user";
    outcome = timeout_errors 61;
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a timeout of hypridle of 62 seconds assembles";
    outcome = timeout_errors 62;
    expectation = [ ];
  }
  {
    name = "the timeout of hypridle dims at half of it, locks at it and suspends at twice it";
    outcome = {
      source = configuration_source timeout_idle;
      timeouts = timeouts timeout_idle;
    };
    expectation = {
      source = "${writeText "hypridle.conf" (configuration_text timeout_idle)}";
      timeouts = [
        "270"
        "290"
        "570"
        "600"
        "630"
        "1200"
      ];
    };
  }
  {
    name = "hypridle without a lock screen is an error of its dependency";
    outcome = error_variants (fixture.desktop_flavor screenless_desktop);
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
  {
    name = "hypridle with a login that offers no actions is an error of the adapter";
    outcome = error_variants actionless_flavor;
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
]
