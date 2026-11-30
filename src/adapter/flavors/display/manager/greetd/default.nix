{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    greetd
    lib
    tuigreet
    writeText
    ;
  inherit (lib) optionalString;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  initial_session_settings = structure "greetd initial session" {
    account = field type.text { };
    command = field type.text { };
  };
  greeting_command = concatStringsSep " " [
    "${tuigreet}/bin/tuigreet"
    "--time"
    "--remember"
    "--remember-session"
    "--sessions"
    "/usr/share/wayland-sessions"
  ];
  initial_session_section = session: ''

    [initial_session]
    user = "${session.account}"
    command = "${session.command}"
  '';
in
adapter {
  port = ports.flavors.display.manager;
  name = "greetd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  settings = structure "greetd" {
    terminal = field type.integer { default = 1; };
    greeting_command = field type.text { default = greeting_command; };
    initial_session = field (type.option initial_session_settings) {
      default = null;
    };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) initial_session;
      session_presence = initial_session != null;
      initial_session_text = optionalString session_presence (
        initial_session_section initial_session
      );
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
        invocation = process.invocation "${greetd}/bin/greetd" [
          "--config"
          "${configuration}"
        ];
      };
    in
    {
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
        })
      ];
    };
}
