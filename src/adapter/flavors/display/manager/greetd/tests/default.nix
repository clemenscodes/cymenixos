{ cymenixos, ... }:
let
  inherit (builtins) elemAt head match;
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
  memory_absence = {
    account = null;
    session = null;
  };
  node = {
    automatic_login = null;
    memory = memory_absence;
    region = { };
  };
  sessions.hyprland.start.command = "/usr/bin/Hyprland";
  seated_outcome =
    seat:
    greetd.implementation {
      inherit node;
      settings = settings // {
        inherit (node) region;
      };
      dependencies = {
        inherit seat sessions;
        login = null;
        region = { };
      };
    };
  logged_service =
    head
      (head
        (greetd.implementation {
          inherit node;
          settings = settings // {
            inherit (node) region;
          };
          dependencies = {
            inherit sessions;
            seat = null;
            login = { };
            region = { };
          };
        }).interface.realization.services
      ).services;
  regional_outcome =
    region: stated_node: stated_settings:
    greetd.implementation {
      node = stated_node;
      settings = stated_settings // {
        inherit (stated_node) region;
      };
      dependencies = {
        inherit sessions;
        region = if region == null then { } else { alice = region; };
        seat = null;
        login = null;
      };
    };
  login_outcome = regional_outcome null;
  outcome = login_outcome node;
  port_key = port: port.key;
  seated_service =
    seat: head (head (seated_outcome seat).interface.realization.services).services;
  inherit ((outcome settings).interface) realization;
  realization_values = [
    (head realization.services)
    (head realization.authentication)
    (head realization.root)
  ];
  argument_text = argument: argument.text;
  service_arguments =
    stated_node: stated_settings:
    let
      stated_outcome = login_outcome stated_node stated_settings;
      first_value = head stated_outcome.interface.realization.services;
    in
    (head first_value.services).invocation.arguments;
  service = head (head realization_values).services;
  configuration_text =
    stated_node: stated_settings:
    elemAt (map argument_text (service_arguments stated_node stated_settings)) 1;
  automatic_login = {
    account = "alice";
    session = "hyprland";
    repetition = false;
  };
  login_node = node // {
    inherit automatic_login;
  };
  repeated_node = node // {
    automatic_login = automatic_login // {
      repetition = true;
    };
  };
  terminal_settings = settings // {
    terminal = 2;
  };
  repeated_outcome = login_outcome repeated_node settings;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
  filled =
    value:
    filling {
      type = greetd.settings;
      inherit value;
    };
  default_greeting = "/tuigreet/bin/tuigreet --sessions /usr/share/wayland-sessions";
  greeting_text =
    stated_node: stated_settings:
    elemAt (match ''.*command = "([^"]*)".*'' (configuration_text stated_node stated_settings)) 0;
  greeting = greeting_text node;
  clock_settings = filled { greeter.clock = true; };
  german_clock = {
    hour_cycle = "twenty_four_hour_cycle";
    patterns = {
      date = "%d.%m.%Y";
      time = null;
    };
  };
  region_clock = clock: { inherit clock; };
  regional_greeting =
    region: stated_node: stated_settings:
    let
      stated_outcome = regional_outcome region stated_node stated_settings;
      first_value = head stated_outcome.interface.realization.services;
      arguments = (head first_value.services).invocation.arguments;
      text = argument_text (elemAt arguments 1);
    in
    elemAt (match ''.*command = "([^"]*)".*'' text) 0;
  unknown_node = node // {
    automatic_login = automatic_login // {
      session = "sway";
    };
  };
  remembering_node = node // {
    memory = {
      account = true;
      session = true;
    };
  };
  forgetting_node = node // {
    memory = {
      account = false;
      session = false;
    };
  };
in
[
  {
    name = "greetd runs on the first terminal";
    outcome = settings.terminal;
    expectation = 1;
  }
  {
    name = "greetd greets with tuigreet without a clock or a memory by default";
    outcome = greeting settings;
    expectation = default_greeting;
  }
  {
    name = "a stated clock of the greeter and the memory of the port reach tuigreet";
    outcome = greeting_text remembering_node (filled {
      greeter.clock = true;
    });
    expectation =
      "/tuigreet/bin/tuigreet --time --remember --remember-session "
      + "--sessions /usr/share/wayland-sessions";
  }
  {
    name = "a memory of the port that is false retains tuigreet without a memory";
    outcome = greeting_text forgetting_node settings;
    expectation = default_greeting;
  }
  {
    name = "the memory is no setting of greetd but of its port";
    outcome = errors { greeter.memory.account = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a stated command of the greeting replaces tuigreet";
    outcome = greeting (filled {
      greeting_command = "/agreety --cmd sh";
    });
    expectation = "/agreety --cmd sh";
  }
  {
    name = "a clock is a boolean, never a text";
    outcome = errors { greeter.clock = "presence"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "greetd creates the cache of tuigreet for the greeter in every activation, so"
      + " --remember retains the last account";
    outcome =
      let
        root_phases = (elemAt realization_values 2).phases;
        invocation_arguments = invocation: map argument_text invocation.arguments;
      in
      map invocation_arguments root_phases.transition;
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
    name = "greetd offers the services, the authentication, the root and the probes of linux";
    outcome = greetd.realizations;
    expectation = [
      "services"
      "authentication"
      "root"
      "probes"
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
      command = "${default_greeting}"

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
      command = "${default_greeting}"

      [initial_session]
      user = "alice"
      command = "/usr/bin/Hyprland"

    '';
  }
  {
    name = "greetd offers a login to its stack and an account to its greeter";
    outcome = [
      (elemAt realization_values 1)
      (removeAttrs (elemAt realization_values 2) [ "phases" ])
    ];
    expectation = [
      {
        services = [
          {
            name = "greetd";
            purpose = "display_login";
          }
        ];
      }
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
  {
    name = "the clock of the region reaches tuigreet as its format of the time";
    outcome = regional_greeting (region_clock german_clock) node clock_settings;
    expectation =
      "/tuigreet/bin/tuigreet --time --time-format '%d.%m.%Y %H:%M' "
      + "--sessions /usr/share/wayland-sessions";
  }
  {
    name = "a pattern of the time of the region wins over its cycle of hours";
    outcome = regional_greeting (region_clock {
      hour_cycle = "twelve_hour_cycle";
      patterns = {
        date = null;
        time = "%H.%M";
      };
    }) node clock_settings;
    expectation =
      "/tuigreet/bin/tuigreet --time --time-format '%H.%M' "
      + "--sessions /usr/share/wayland-sessions";
  }
  {
    name = "a region without a clock retains the format of tuigreet";
    outcome = regional_greeting (region_clock {
      hour_cycle = null;
      patterns = {
        date = null;
        time = null;
      };
    }) node clock_settings;
    expectation = "/tuigreet/bin/tuigreet --time --sessions /usr/share/wayland-sessions";
  }
  {
    name = "the region reaches no tuigreet without a clock";
    outcome = regional_greeting (region_clock german_clock) node settings;
    expectation = default_greeting;
  }
  {
    name = "an exception that declines the region retains the format of tuigreet";
    outcome = regional_greeting (region_clock german_clock) (
      node // { region = null; }
    ) clock_settings;
    expectation = "/tuigreet/bin/tuigreet --time --sessions /usr/share/wayland-sessions";
  }
  {
    name = "an exception of the region overrides the cycle of its hours";
    outcome = regional_greeting (region_clock german_clock) (
      node // { region.clock.hour_cycle = "twelve_hour_cycle"; }
    ) clock_settings;
    expectation =
      "/tuigreet/bin/tuigreet --time --time-format '%d.%m.%Y %I:%M %p' "
      + "--sessions /usr/share/wayland-sessions";
  }
  {
    name = "an automatic login into a session the flavor lacks is an error and no session";
    outcome =
      let
        unknown_outcome = login_outcome unknown_node settings;
      in
      {
        errors = map error_summary unknown_outcome.errors;
        configuration = configuration_text unknown_node settings;
      };
    expectation = {
      errors = [
        {
          variant = "type_mismatch";
          path = [
            "automatic_login"
            "session"
          ];
        }
      ];
      configuration = configuration_text node settings;
    };
  }
]
