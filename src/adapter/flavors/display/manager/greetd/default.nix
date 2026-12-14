{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep filter;
  inherit (packages)
    coreutils
    greetd
    lib
    tuigreet
    writeText
    ;
  inherit (lib) optional optionalString;
  inherit (cymenixos)
    adapter
    concern
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  cache_directory = "/var/cache/tuigreet";
  cache_invocation = process.invocation "${coreutils}/bin/install" [
    "--directory"
    "--owner=greeter"
    "--group=greeter"
    "--mode=0755"
    cache_directory
  ];
  greeter = structure "tuigreet" {
    clock = field type.boolean { default = false; };
  };
  switch_arguments =
    switch: argument: optional (switch != null && switch) argument;
  cycle_patterns = {
    twelve_hour_cycle = "%I:%M %p";
    twenty_four_hour_cycle = "%H:%M";
  };
  clock_pattern =
    clock:
    let
      inherit (clock) hour_cycle patterns;
      cycle_pattern =
        if hour_cycle == null then null else cycle_patterns.${hour_cycle};
      time_pattern = if patterns.time == null then cycle_pattern else patterns.time;
      stated_patterns = filter (pattern: pattern != null) [
        patterns.date
        time_pattern
      ];
    in
    if stated_patterns == [ ] then null else concatStringsSep " " stated_patterns;
  format_arguments =
    clock: pattern:
    optional (clock && pattern != null) "--time-format '${pattern}'";
  tuigreet_command =
    greeter_settings: memory: pattern:
    concatStringsSep " " (
      [ "${tuigreet}/bin/tuigreet" ]
      ++ switch_arguments greeter_settings.clock "--time"
      ++ format_arguments greeter_settings.clock pattern
      ++ switch_arguments memory.account "--remember"
      ++ switch_arguments memory.session "--remember-session"
      ++ [
        "--sessions"
        "/usr/share/wayland-sessions"
      ]
    );
  initial_session_section = account: start: ''

    [initial_session]
    user = "${account}"
    command = "${start.command}"
  '';
  session_error =
    session:
    error.mismatch.type {
      path = [
        "automatic_login"
        "session"
      ];
      expectation = "a session of flavors.(flavor).display.sessions";
      finding = session;
    };
  repetition_error = error.mismatch.type {
    path = [
      "automatic_login"
      "repetition"
    ];
    expectation = "no repetition, the one initial session greetd starts";
    finding = "a repetition of the login";
  };
  greeter_probe = cymenixos.tree.families."flavors/display/manager/greeter_probe";
in
adapter {
  port = ports.flavors.display.manager;
  name = "greetd";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "authentication"
    "root"
    "probes"
  ];
  required_realizations = [
    "authentication"
    "root"
  ];
  dependencies = {
    seat = type.option (type.adapter ports.flavors.session.seat);
    login = type.option (type.adapter ports.flavors.session.login);
    region = type.map (type.adapter ports.flavors.region);
  };
  settings = structure "greetd" {
    terminal = field type.integer { default = 1; };
    greeter = field greeter { default = { }; };
    greeting_command = field (type.option type.text) { default = null; };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) automatic_login memory;
      inherit (dependencies) sessions;
      region_concern = concern {
        port = ports.flavors.region;
        interface = cymenixos.appearance.shared_interface dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      region = region_concern.value;
      pattern = if region == null then null else clock_pattern region.clock;
      greeting =
        if settings.greeting_command == null then
          tuigreet_command settings.greeter memory pattern
        else
          settings.greeting_command;
      seat_presence = dependencies.seat != null;
      seat_ports = optional seat_presence ports.flavors.session.seat;
      login_ports = optional (dependencies.login != null) ports.flavors.session.login;
      login_presence = automatic_login != null;
      session_presence = login_presence && sessions ? ${automatic_login.session};
      session_errors = optional (login_presence && !session_presence) (
        session_error automatic_login.session
      );
      session_start = sessions.${automatic_login.session}.start;
      initial_session_text = optionalString session_presence (
        initial_session_section automatic_login.account session_start
      );
      repetition_presence = login_presence && automatic_login.repetition;
      configuration = writeText "greetd.toml" ''
        [terminal]
        vt = ${toString settings.terminal}

        [default_session]
        user = "greeter"
        command = "${greeting}"
        ${initial_session_text}
      '';
      service = {
        name = "greetd";
        log.name = "greetd";
        dependencies = seat_ports ++ login_ports;
        invocation = process.invocation "${greetd}/bin/greetd" [
          "--config"
          "${configuration}"
        ];
      };
    in
    {
      errors =
        session_errors
        ++ optional repetition_presence repetition_error
        ++ region_concern.errors;
      interface.realization = {
        probes = [ { probes = [ (greeter_probe.probe sessions) ]; } ];
        services = [ { services = [ service ]; } ];
        authentication = [
          {
            services = [
              {
                name = "greetd";
                purpose = "display_login";
              }
            ];
          }
        ];
        root = [
          {
            service_accounts = [
              {
                name = "greeter";
                home = "/var/lib/greeter";
              }
            ];
            phases.transition = [ cache_invocation ];
          }
        ];
      };
    };
}
