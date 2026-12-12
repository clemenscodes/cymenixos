{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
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
    contribution
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  cache_directory = "/var/cache/tuigreet";
  cache_step =
    process.program_step "tuigreet_cache" "${coreutils}/bin/install"
      [
        "--directory"
        "--owner=greeter"
        "--group=greeter"
        "--mode=0755"
        cache_directory
      ]
      [ "activation" ];
  greeting_command = concatStringsSep " " [
    "${tuigreet}/bin/tuigreet"
    "--time"
    "--remember"
    "--remember-session"
    "--sessions"
    "/usr/share/wayland-sessions"
  ];
  initial_session_section = automatic_login: ''

    [initial_session]
    user = "${automatic_login.account}"
    command = "${automatic_login.session.command}"
  '';
  repetition_error = error.mismatch.type {
    path = [
      "automatic_login"
      "repetition"
    ];
    expectation = "a single login, the one initial session greetd starts";
    finding = "repeated_login";
  };
in
adapter {
  port = ports.flavors.display.manager;
  name = "greetd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  dependencies = {
    seat = type.option (type.adapter ports.flavors.session.seat);
    login = type.option (type.adapter ports.flavors.session.login);
  };
  settings = structure "greetd" {
    terminal = field type.integer { default = 1; };
    greeting_command = field type.text { default = greeting_command; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) automatic_login;
      seat_presence = dependencies.seat != null;
      seat_ports = optional seat_presence ports.flavors.session.seat;
      login_ports = optional (dependencies.login != null) ports.flavors.session.login;
      login_presence = automatic_login != null;
      initial_session_text = optionalString login_presence (
        initial_session_section automatic_login
      );
      repetition_presence =
        login_presence && automatic_login.repetition == "repeated_login";
      configuration = writeText "greetd.toml" ''
        [terminal]
        vt = ${toString settings.terminal}

        [default_session]
        user = "greeter"
        command = "${settings.greeting_command}"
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
      errors = optional repetition_presence repetition_error;
      contributions = [
        (contribution ports.flavors.startup.init { services = [ service ]; })
        (contribution ports.flavors.security.authentication.stack {
          services = [ { name = "greetd"; } ];
        })
        (contribution ports.flavors.base.hierarchy {
          service_accounts = [
            {
              name = "greeter";
              home = "/var/lib/greeter";
            }
          ];
          steps.transition = [ cache_step ];
        })
      ];
    };
}
