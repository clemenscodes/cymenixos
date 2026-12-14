{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatLists
    concatStringsSep
    filter
    head
    readFile
    replaceStrings
    ;
  inherit (packages)
    hypridle
    lib
    playerctl
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArg
    getExe
    optional
    optionals
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (ports.flavors.session) desktop;
  idle_program = getExe hypridle;
  idle_service = {
    name = "hypridle";
    invocation = process.invocation idle_program [ ];
  };
  playback_program =
    suspension:
    writeShellApplication {
      name = "suspension";
      runtimeInputs = [ playerctl ];
      text = ''
        if player_states="$(playerctl --all-players status)"; then
          if [[ "$player_states" == *Playing* ]]; then
            exit 0
          fi
        fi
        exec ${suspension}
      '';
    };
  template = readFile ./foreign_code/hypridle.conf;

  seconds = delay: toString (delay.milliseconds / 1000);
  hyprlang_text = text: replaceStrings [ "#" ] [ "##" ] text;
  listener_text =
    {
      delay,
      expiry,
      resumption ? null,
    }:
    let
      resumption_lines = optional (resumption != null) "  on-resume=${resumption}";
      lines = [
        "listener {"
      ]
      ++ resumption_lines
      ++ [
        "  on-timeout=${expiry}"
        "  timeout=${seconds delay}"
        "}"
      ];
    in
    concatStringsSep "\n" lines;
  warning_listeners =
    sender: warning:
    optional (warning != null) {
      inherit (warning) delay;
      expiry = hyprlang_text "${sender} ${escapeShellArg warning.message}";
    };
  dimming_listeners =
    dimming: sender: backlight:
    optionals (dimming != null) (
      warning_listeners sender dimming.warning
      ++ [
        {
          inherit (dimming) delay;
          expiry = "${backlight.commands.dimming} ${toString dimming.reduction}";
          resumption = backlight.commands.restoration;
        }
      ]
    );
  lock_listeners =
    lock: actions: sender:
    optionals (lock != null) (
      warning_listeners sender lock.warning
      ++ [
        {
          inherit (lock) delay;
          expiry = actions.lock;
        }
      ]
    );
  display_listeners =
    display: power:
    optional (display != null) {
      inherit (display) delay;
      expiry = power.deactivation;
      resumption = power.activation;
    };
  suspension_command =
    suspension: actions:
    if suspension.playback_exception then
      getExe (playback_program actions.suspension)
    else
      actions.suspension;
  suspension_listeners =
    suspension: actions:
    optional (suspension != null) {
      inherit (suspension) delay;
      expiry = suspension_command suspension actions;
    };
  listeners =
    {
      stages,
      actions,
      sender,
      power,
      backlight,
    }:
    concatLists [
      (dimming_listeners stages.dimming sender backlight)
      (lock_listeners stages.lock actions sender)
      (display_listeners stages.display power)
      (suspension_listeners stages.suspension actions)
    ];
  delay_entries =
    stages:
    let
      warning_entry =
        name: warning:
        optional (warning != null) {
          path = [
            "stages"
            name
            "warning"
            "delay"
          ];
          inherit (warning) delay;
        };
      stage_entries =
        name:
        let
          stage = stages.${name};
          stage_entry = {
            path = [
              "stages"
              name
              "delay"
            ];
            inherit (stage) delay;
          };
        in
        optionals (stage != null) (
          [ stage_entry ] ++ warning_entry name (stage.warning or null)
        );
    in
    concatLists (
      map stage_entries [
        "dimming"
        "lock"
        "display"
        "suspension"
      ]
    );
  fractional_delay =
    entry:
    let
      inherit (entry.delay) milliseconds;
    in
    milliseconds < 1000 || milliseconds / 1000 * 1000 != milliseconds;
  delay_error =
    entry:
    error.mismatch.type {
      path = entry.path ++ [ "milliseconds" ];
      expectation = "a delay of whole seconds, at least one, as hypridle counts seconds";
      finding = "${toString entry.delay.milliseconds} milliseconds";
    };
  delay_errors =
    stages: map delay_error (filter fractional_delay (delay_entries stages));
  lock_paths =
    node:
    optional (node.stages.lock != null) [
      "stages"
      "lock"
    ]
    ++ optional node.sleep.lock [
      "sleep"
      "lock"
    ];
  action_paths =
    node:
    lock_paths node
    ++ optional (node.stages.suspension != null) [
      "stages"
      "suspension"
    ];
  action_error =
    path:
    error.mismatch.type {
      inherit path;
      expectation = "a login that states the actions of a session";
      finding = "no login with actions";
    };
  screen_error =
    path:
    error.mismatch.type {
      inherit path;
      expectation = "a lock screen that offers the command that locks";
      finding = "no lock screen";
    };
  stated_warning_names =
    stages:
    let
      warning_presence = name: (stages.${name}.warning or null) != null;
    in
    filter warning_presence [
      "dimming"
      "lock"
    ];
  sender_error =
    name:
    error.mismatch.type {
      path = [
        "stages"
        name
        "warning"
      ];
      expectation = "notifications or a panel that offer a sender of a notification";
      finding = "no sender of a notification";
    };
  sender_errors =
    stages: sender:
    if sender == null then map sender_error (stated_warning_names stages) else [ ];
  power_error = error.mismatch.type {
    path = [
      "stages"
      "display"
    ];
    expectation = "a desktop that offers the commands that switch the display off and on";
    finding = "no such desktop";
  };
  power_errors =
    stages: power: optional (stages.display != null && power == null) power_error;
  backlight_error = error.mismatch.type {
    path = [
      "stages"
      "dimming"
    ];
    expectation = "a backlight that offers the commands of its dimming and its restoration";
    finding = "no backlight";
  };
  backlight_errors =
    stages: backlight:
    optional (stages.dimming != null && backlight == null) backlight_error;
  panel_service = panel: panel.notifications;
  service_presence = service: service != null;
  service_sender = service: service.sender;
  notification_sender =
    { notifications, panels }:
    let
      panel_services = filter service_presence (
        map panel_service (attrValues panels)
      );
      services = optional (notifications != null) notifications ++ panel_services;
      senders = map service_sender services;
    in
    if senders == [ ] then null else head senders;
  configuration =
    {
      node,
      settings,
      actions,
      screen,
      sender,
      power,
      backlight,
    }:
    let
      sleep_lock = if node.sleep.lock then actions.lock else "";
      inhibitor_disregard = if settings.inhibitors then "false" else "true";
      stage_listeners = listeners {
        inherit (node) stages;
        inherit
          actions
          sender
          power
          backlight
          ;
      };
      listener_texts = map listener_text stage_listeners;
      screen_command = if screen == null then "" else screen.command;
      replacements = [
        sleep_lock
        screen_command
        inhibitor_disregard
        (concatStringsSep "\n\n" listener_texts)
      ];
      text = replaceStrings [
        "@sleep_lock@"
        "@screen_lock@"
        "@inhibitor_disregard@"
        "@listeners@"
      ] replacements template;
    in
    writeText "hypridle.conf" text;
in
adapter {
  port = desktop.lock.idle;
  name = "hypridle";
  settings = structure "hypridle" {
    inhibitors = structure.field type.boolean { default = true; };
  };
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies)
        login
        screen
        desktop
        backlight
        ;
      actions = if login == null then null else login.actions;
      sender = notification_sender {
        inherit (dependencies) notifications panels;
      };
      power = if desktop == null then null else desktop.display.power;
      action_errors =
        if actions == null then map action_error (action_paths node) else [ ];
      screen_errors =
        if screen == null then map screen_error (lock_paths node) else [ ];
      errors =
        delay_errors node.stages
        ++ action_errors
        ++ screen_errors
        ++ sender_errors node.stages sender
        ++ power_errors node.stages power
        ++ backlight_errors node.stages backlight;
      idle_configuration = configuration {
        inherit
          node
          settings
          actions
          screen
          sender
          power
          backlight
          ;
      };
      outcome.interface.realization.home = [
        {
          session.services.graphical_session = [ idle_service ];
          programs = [ hypridle ];
          files = [
            {
              path = ".config/hypr/hypridle.conf";
              source = "${idle_configuration}";
            }
          ];
        }
      ];
    in
    if errors == [ ] then outcome else { inherit errors; };
}
