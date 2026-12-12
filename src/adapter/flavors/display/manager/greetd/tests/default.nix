{ cymenixos, ... }:
let
  inherit (builtins) elemAt head;
  inherit (cymenixos)
    filling
    type
    ;
  lib = {
    optional = condition: value: if condition then [ value ] else [ ];
    optionalString = condition: text: if condition then text else "";
  };
  packages = {
    inherit lib;
    coreutils = "/coreutils";
    greetd = "/greetd";
    tuigreet = "/tuigreet";
    writeText = _: text: text;
  };
  greetd = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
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
  node.automatic_login = null;
  seated_outcome =
    seat:
    greetd.implementation {
      inherit node;
      inherit settings;
      dependencies = {
        inherit seat;
        login = null;
      };
    };
  logged_service =
    head
      (head
        (greetd.implementation {
          inherit node;
          inherit settings;
          dependencies = {
            seat = null;
            login = { };
          };
        }).contributions
      ).value.services;
  login_outcome =
    stated_node: stated_settings:
    greetd.implementation {
      node = stated_node;
      settings = stated_settings;
      dependencies = {
        seat = null;
        login = null;
      };
    };
  outcome = login_outcome node;
  port_key = port: port.key;
  seated_service =
    seat: head (head (seated_outcome seat).contributions).value.services;
  inherit (outcome settings) contributions;
  contribution_value = contribution: contribution.value;
  contribution_values = map contribution_value contributions;
  contribution_receiver = contribution: contribution.receiver.key;
  contribution_receivers = map contribution_receiver contributions;
  argument_text = argument: argument.text;
  service_arguments =
    stated_node: stated_settings:
    let
      stated_outcome = login_outcome stated_node stated_settings;
      first_value = (head stated_outcome.contributions).value;
    in
    (head first_value.services).invocation.arguments;
  service = head (head contribution_values).services;
  configuration_text =
    stated_node: stated_settings:
    elemAt (map argument_text (service_arguments stated_node stated_settings)) 1;
  automatic_login = {
    account = "alice";
    session = {
      desktop_entry = "hyprland.desktop";
      command = "/usr/bin/Hyprland";
    };
    repetition = "single_login";
  };
  login_node.automatic_login = automatic_login;
  repeated_node.automatic_login = automatic_login // {
    repetition = "repeated_login";
  };
  terminal_settings = settings // {
    terminal = 2;
  };
  repeated_outcome = login_outcome repeated_node settings;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
in
[
  {
    name = "greetd runs on the first terminal";
    outcome = settings.terminal;
    expectation = 1;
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
    name =
      "greetd creates the cache of tuigreet for the greeter in every activation, so"
      + " --remember keeps the last account";
    outcome =
      let
        hierarchy_steps = (elemAt contribution_values 2).steps;
        step_arguments = step: map argument_text step.invocation.arguments;
      in
      map step_arguments hierarchy_steps.transition;
    expectation =
      let
        arguments = [
          "--directory"
          "--owner=greeter"
          "--group=greeter"
          "--mode=0755"
          "/var/cache/tuigreet"
        ];
      in
      [ arguments ];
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
      inherit (service.invocation) program;
    };
    expectation = {
      name = "greetd";
      program = "/greetd/bin/greetd";
    };
  }
  {
    name = "the configuration of greetd without a session has its greeter only";
    outcome = configuration_text node settings;
    expectation = ''
      [terminal]
      vt = 1

      [default_session]
      user = "greeter"
      command = "${settings.greeting_command}"

    '';
  }
  {
    name = "an automatic login adds its account and the command of its session";
    outcome = configuration_text login_node terminal_settings;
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
      (removeAttrs (elemAt contribution_values 2) [ "steps" ])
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
    name = "an automatic login that greetd starts once yields no error";
    outcome = (login_outcome login_node settings).errors;
    expectation = [ ];
  }
  {
    name = "a repeated automatic login is an error at greetd, which starts it once";
    outcome = map error_summary repeated_outcome.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "automatic_login"
          "repetition"
        ];
      }
    ];
  }
  {
    name = "the initial session is no setting of greetd but of its port";
    outcome = errors { initial_session.account = "alice"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a terminal of greetd that is no integer is a mismatch";
    outcome = errors { terminal = "tty1"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "greetd starts no sooner than the seat of its flavor";
    outcome = map port_key (seated_service { }).dependencies;
    expectation = [ "flavors.(flavor).session.seat" ];
  }
  {
    name = "greetd starts no sooner than the login of its flavor is ready";
    outcome = map port_key logged_service.dependencies;
    expectation = [ "flavors.(flavor).session.login" ];
  }
  {
    name = "greetd waits for no seat where its flavor has none";
    outcome = (seated_service null).dependencies;
    expectation = [ ];
  }
]
