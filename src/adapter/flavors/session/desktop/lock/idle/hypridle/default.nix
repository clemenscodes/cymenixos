{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    brightnessctl
    hypridle
    lib
    libnotify
    playerctl
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe optional;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    process
    ;
  inherit (ports.flavors.session) desktop;
  idle_program = getExe hypridle;
  idle_service = {
    name = "hypridle";
    invocation = process.invocation idle_program [ ];
  };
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
  template = readFile ./foreign_code/hypridle.conf;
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
  minimum_timeout = 62;
  timeout_error =
    timeout:
    error.mismatch.type {
      path = [
        "timeout"
        "seconds"
      ];
      expectation =
        "a timeout of at least ${toString minimum_timeout} seconds, "
        + "so every listener of hypridle waits a positive time";
      finding = "${toString timeout} seconds";
    };
  action_error = error.mismatch.type {
    path = [ "adapter" ];
    expectation = "a login that states the actions of a session";
    finding = "a login without actions";
  };
  configuration =
    {
      timeout,
      actions,
      screen,
    }:
    let
      suspension = suspension_program actions.suspension;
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
        (getExe suspension)
        (toString (timeout * 2))
      ];
      text = replaceStrings placeholders replacements template;
    in
    writeText "hypridle.conf" text;
in
adapter {
  port = desktop.lock.idle;
  name = "hypridle";
  receivers = [ ports.preferences ];
  implementation =
    { node, dependencies, ... }:
    let
      inherit (node.timeout) seconds;
      inherit (dependencies) login screen;
      inherit (login) actions;
      shortness = seconds < minimum_timeout;
      timeout_errors = optional shortness (timeout_error seconds);
      action_errors = optional (actions == null) action_error;
      errors = timeout_errors ++ action_errors;
      idle_configuration = configuration {
        timeout = seconds;
        inherit actions screen;
      };
      outcome = {
        contributions = [
          (contribution ports.preferences {
            session.services.graphical_session = [ idle_service ];
            programs = [ hypridle ];
            files = [
              {
                path = ".config/hypr/hypridle.conf";
                source = "${idle_configuration}";
              }
            ];
          })
        ];
      };
    in
    if errors == [ ] then outcome else { inherit errors; };
}
