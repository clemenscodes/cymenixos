{ core, platform }:
let
  inherit (builtins) elemAt head;
  inherit (core.module_system) filling type;
  lib.optionalString = condition: text: if condition then text else "";
  packages = {
    inherit lib;
    greetd = "/greetd";
    tuigreet = "/tuigreet";
    writeText = _: text: text;
  };
  greetd = import ../. {
    inherit core packages;
    inherit (platform.tree) ports;
  };
  settings = filling {
    type = greetd.settings;
    value = { };
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = greetd.settings;
        inherit value;
      }
    );
  outcome =
    stated_settings:
    greetd.implementation {
      node = { };
      settings = stated_settings;
    };
  inherit (outcome settings) contributions;
  contribution_value = contribution: contribution.value;
  contribution_values = map contribution_value contributions;
  contribution_receiver = contribution: contribution.receiver.key;
  contribution_receivers = map contribution_receiver contributions;
  argument_text = argument: argument.text;
  service_arguments =
    stated_settings:
    let
      first_value = (head (outcome stated_settings).contributions).value;
    in
    (head first_value.services).invocation.arguments;
  service = head (head contribution_values).services;
  configuration_text =
    stated_settings:
    elemAt (map argument_text (service_arguments stated_settings)) 1;
  session_settings = settings // {
    terminal = 2;
    initial_session = {
      account = "alice";
      command = "/usr/bin/Hyprland";
    };
  };
in
[
  {
    name = "greetd runs on the first terminal and has no initial session";
    outcome = {
      inherit (settings) terminal initial_session;
    };
    expectation = {
      terminal = 1;
      initial_session = null;
    };
  }
  {
    name = "greetd greets with tuigreet and remembers the session by default";
    outcome =
      settings.greeting_command
      == "/tuigreet/bin/tuigreet --time --remember --remember-session "
      + "--sessions /usr/share/wayland-sessions";
    expectation = true;
  }
  {
    name = "greetd contributes to the init, the stack and the hierarchy";
    outcome = contribution_receivers;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "greetd starts its binary with its configuration as one service";
    outcome = {
      inherit (service) name;
      program = service.invocation.program;
    };
    expectation = {
      name = "greetd";
      program = "/greetd/bin/greetd";
    };
  }
  {
    name = "the configuration of greetd without a session has its greeter only";
    outcome = configuration_text settings;
    expectation = ''
      [terminal]
      vt = 1

      [default_session]
      user = "greeter"
      command = "${settings.greeting_command}"

    '';
  }
  {
    name = "an initial session adds its account and its command";
    outcome = configuration_text session_settings;
    expectation = ''
      [terminal]
      vt = 2

      [default_session]
      user = "greeter"
      command = "${settings.greeting_command}"

      [initial_session]
      user = "alice"
      command = "/usr/bin/Hyprland"

    '';
  }
  {
    name = "greetd offers a login to its stack and an account to its greeter";
    outcome = [
      (elemAt contribution_values 1)
      (elemAt contribution_values 2)
    ];
    expectation = [
      { services = [ { name = "greetd"; } ]; }
      {
        service_accounts = [
          {
            name = "greeter";
            home = "/var/lib/greeter";
          }
        ];
      }
    ];
  }
  {
    name = "an initial session without its command misses a field";
    outcome = errors { initial_session.account = "alice"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an initial session with its account and its command conforms";
    outcome = errors {
      initial_session = {
        account = "alice";
        command = "/usr/bin/Hyprland";
      };
    };
    expectation = [ ];
  }
  {
    name = "a terminal of greetd that is no integer is a mismatch";
    outcome = errors { terminal = "tty1"; };
    expectation = [ "type_mismatch" ];
  }
]
