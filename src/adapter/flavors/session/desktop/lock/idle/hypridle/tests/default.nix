{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    elemAt
    filter
    genList
    head
    isList
    match
    removeAttrs
    split
    ;
  inherit (cymenixos)
    filling
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    channel_values "home" cymenixos.linux.structures.channels.home;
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
  values =
    idle: path: cymenixos.linux.field_values path (offered_values (timer idle));
  entry_path = entry: entry.path;
  service_name = service: service.name;
  inherit (fixture) program_name;
  error_variant = stated_error: stated_error.variant;
  error_variants = flavor: map error_variant (idle_instance flavor).errors;
  idle_errors = idle: error_variants (fixture.desktop_flavor (desktop idle));
  port_node = cymenixos.tree.nodes."flavors/session/desktop/lock/idle";
  hypridle = port_node.adapters.hypridle;
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  text_hypridle = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  assembly = fixture.machine {
    flavor = fixture.desktop_flavor (desktop { });
  };
  inherit (assembly.outcome) interfaces;
  inherit (interfaces."flavors.console.session.login") actions;
  screen_path = "preferences.alice.flavors.console.session.desktop.lock.screen";
  screen = interfaces.${screen_path};
  desktop_interface =
    interfaces."preferences.alice.flavors.console.session.desktop";
  notification_sender = "${cymenixos.packages.libnotify}/bin/notify-send";
  panel_sender = "/run/panel/bin/notification-sender";
  backlight.commands = {
    dimming = "/run/backlight/bin/backlight-dimming";
    restoration = "/run/backlight/bin/backlight-restoration";
  };
  dependencies = {
    login.actions = actions;
    inherit screen;
    desktop = desktop_interface;
    notifications.sender = notification_sender;
    panels = { };
    inherit backlight;
  };
  panel_dependencies = dependencies // {
    notifications = null;
    panels = {
      bar.notifications = null;
      shell.notifications.sender = panel_sender;
    };
  };
  powerless_dependencies = dependencies // {
    desktop.display.power = null;
  };
  backlightless_dependencies = dependencies // {
    backlight = null;
  };
  senderless_dependencies = dependencies // {
    notifications = null;
  };
  implementation_outcome =
    stated_dependencies: idle:
    text_hypridle.implementation {
      node = filling {
        type = port_node.port.settings;
        value = removeAttrs idle [ "adapters" ];
      };
      settings = filling {
        type = hypridle.settings;
        value = idle.adapters.hypridle or { };
      };
      dependencies = stated_dependencies;
    };
  implementation_errors =
    stated_dependencies: idle:
    map error_variant
      (implementation_outcome stated_dependencies idle).errors or [ ];
  configuration_text =
    stated_dependencies: idle:
    let
      outcome = implementation_outcome stated_dependencies idle;
      files = cymenixos.linux.field_values [
        "files"
      ] outcome.interface.realization.home;
    in
    (head files).source;
  text_line = line: !isList line;
  configuration_lines =
    stated_dependencies: idle:
    filter text_line (split "\n" (configuration_text stated_dependencies idle));
  captures_with =
    stated_dependencies: pattern: idle:
    let
      line_match = line: match pattern line;
      capture_presence = capture: capture != null;
      lines = configuration_lines stated_dependencies idle;
    in
    map head (filter capture_presence (map line_match lines));
  captures = captures_with dependencies;
  timeouts = captures "  timeout=([0-9]+)";
  expiries = captures "  on-timeout=(.*)";
  resumptions = captures "  on-resume=(.*)";
  panel_expiries = captures_with panel_dependencies "  on-timeout=(.*)";
  warned_lock.stages.lock = {
    delay = seconds 60;
    warning = {
      delay = seconds 30;
      message = "Locking session soon...";
    };
  };
  display_idle.stages.display.delay = seconds 60;
  general_value = name: idle: head (captures "  ${name}=(.*)" idle);
  seconds = count: { milliseconds = count * 1000; };
  stages = {
    dimming = {
      delay = seconds 1490;
      reduction = 10;
      warning = {
        delay = seconds 1470;
        message = "Idle! dimming colors soon...";
      };
    };
    lock = {
      delay = seconds 3000;
      warning = {
        delay = seconds 2970;
        message = "Locking session soon...";
      };
    };
    display.delay = seconds 3030;
    suspension = {
      delay = seconds 6000;
      playback_exception = true;
    };
  };
  staged_idle = { inherit stages; };
  playback_idle.stages.suspension.delay = seconds 600;
  screenless_desktop = {
    adapter = "hyprland";
    lock.idle.adapter = "hypridle";
  };
  locking_screenless_desktop = screenless_desktop // {
    lock.idle = {
      adapter = "hypridle";
      stages.lock.delay = seconds 60;
    };
  };
  idle_flavor = fixture.desktop_flavor (desktop { });
  suspending_flavor = fixture.desktop_flavor (desktop playback_idle);
  suspending_actionless_flavor = suspending_flavor // {
    session = suspending_flavor.session // {
      login.adapter = "agetty";
    };
  };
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
    name = "hypridle without stages listens for nothing and locks only on request";
    outcome = {
      timeouts = timeouts { };
      sleep = general_value "before_sleep_cmd" { };
      lock = general_value "lock_cmd" { };
    };
    expectation = {
      timeouts = [ ];
      sleep = "";
      lock = screen.command;
    };
  }
  {
    name = "hypridle waits the delay of every stage and every warning in seconds";
    outcome = timeouts staged_idle;
    expectation = [
      "1470"
      "1490"
      "2970"
      "3000"
      "3030"
      "6000"
    ];
  }
  {
    name = "hypridle warns with the message, dims by the reduction and locks through the login";
    outcome = genList (elemAt (expiries staged_idle)) 4;
    expectation = [
      "${notification_sender} 'Idle! dimming colors soon...'"
      "${backlight.commands.dimming} 10"
      "${notification_sender} 'Locking session soon...'"
      actions.lock
    ];
  }
  {
    name = "hypridle restores the brightness through the backlight at the next input";
    outcome = head (resumptions {
      stages.dimming = stages.dimming // {
        warning = null;
      };
    });
    expectation = backlight.commands.restoration;
  }
  {
    name = "a dimming of hypridle without a backlight is an error of the adapter";
    outcome = implementation_errors backlightless_dependencies {
      stages.dimming = {
        delay = seconds 60;
        reduction = 10;
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "hypridle without a dimming needs no backlight";
    outcome = implementation_errors backlightless_dependencies display_idle;
    expectation = [ ];
  }
  {
    name = "hypridle doubles a hash of a message, so hyprlang reads no comment in it";
    outcome = expiries {
      stages.lock = {
        delay = seconds 60;
        warning = {
          delay = seconds 30;
          message = "Lock #1";
        };
      };
    };
    expectation = [
      "${notification_sender} 'Lock ##1'"
      actions.lock
    ];
  }
  {
    name =
      "hypridle suspends through the login, "
      + "unless a player plays where the exception is stated";
    outcome = {
      direct = expiries playback_idle;
      exception =
        match "/nix/store/[a-z0-9]+-suspension/bin/suspension" (
          elemAt (expiries staged_idle) 5
        ) != null;
    };
    expectation = {
      direct = [ actions.suspension ];
      exception = true;
    };
  }
  {
    name = "hypridle sends a warning through the sender of a panel without notifications";
    outcome = panel_expiries warned_lock;
    expectation = [
      "${panel_sender} 'Locking session soon...'"
      actions.lock
    ];
  }
  {
    name = "a warning of hypridle without a sender of a notification is an error of the adapter";
    outcome = implementation_errors senderless_dependencies warned_lock;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "hypridle without a warning needs no sender of a notification";
    outcome = implementation_errors senderless_dependencies display_idle;
    expectation = [ ];
  }
  {
    name = "hypridle switches the display off and on through the commands of the desktop";
    outcome = {
      expiries = expiries display_idle;
      resumptions = resumptions display_idle;
    };
    expectation = {
      expiries = [ desktop_interface.display.power.deactivation ];
      resumptions = [ desktop_interface.display.power.activation ];
    };
  }
  {
    name = "a display stage of hypridle without the power commands of a desktop is an error";
    outcome = implementation_errors powerless_dependencies display_idle;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "hypridle locks before sleep where the lock of sleep is stated";
    outcome = general_value "before_sleep_cmd" { sleep.lock = true; };
    expectation = actions.lock;
  }
  {
    name = "hypridle respects every inhibitor by default and disregards them where stated";
    outcome = map (general_value "ignore_dbus_inhibit") [
      { }
      { adapters.hypridle.inhibitors = false; }
    ];
    expectation = [
      "false"
      "true"
    ];
  }
  {
    name = "a delay of hypridle that is no whole second is an error of the adapter for every user";
    outcome = idle_errors { stages.lock.delay.milliseconds = 1500; };
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a delay of hypridle of whole seconds assembles";
    outcome = idle_errors { stages.lock.delay = seconds 1; };
    expectation = [ ];
  }
  {
    name = "hypridle without a lock screen and without a stage that locks assembles";
    outcome = error_variants (fixture.desktop_flavor screenless_desktop);
    expectation = [ ];
  }
  {
    name = "hypridle with a stage that locks and without a lock screen is an error";
    outcome = error_variants (fixture.desktop_flavor locking_screenless_desktop);
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "hypridle with a login that offers no actions and without a stage assembles";
    outcome = error_variants actionless_flavor;
    expectation = [ ];
  }
  {
    name = "hypridle with a stage that suspends and a login without actions is an error";
    outcome = error_variants suspending_actionless_flavor;
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
]
