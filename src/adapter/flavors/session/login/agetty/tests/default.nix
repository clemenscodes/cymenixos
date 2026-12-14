{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    head
    length
    removeAttrs
    ;
  packages = {
    lib.optional = condition: value: if condition then [ value ] else [ ];
    shadow = "/shadow";
    util-linux = "/util-linux";
  };
  agetty = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  node = {
    actions = null;
  };
  outcome =
    terminals:
    agetty.implementation {
      inherit node;
      settings = { inherit terminals; };
    };
  realization = terminals: (outcome terminals).interface.realization;
  action_node = node // {
    actions = {
      lid_switch = {
        machine = "suspension";
        dock = null;
      };
      keys.power = "power_off";
    };
  };
  action_errors =
    (agetty.implementation {
      node = action_node;
      settings.terminals = [ "tty1" ];
    }).errors;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
  init = terminals: head (realization terminals).services;
  stack = terminals: head (realization terminals).authentication;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
in
[
  {
    name = "agetty offers the first terminal by default and takes a list of terminals";
    outcome = {
      stated_value =
        (cymenixos.filling {
          type = agetty.settings;
          value = { };
        }).terminals;
      errors = map (stated_error: stated_error.variant) (
        cymenixos.type.errors {
          type = agetty.settings;
          value.terminals = "tty1";
        }
      );
    };
    expectation = {
      stated_value = [ "tty1" ];
      errors = [ "type_mismatch" ];
    };
  }
  {
    name = "agetty offers the services and the authentication of the interface linux";
    outcome = agetty.realizations;
    expectation = [
      "services"
      "authentication"
    ];
  }
  {
    name = "agetty runs one service for every terminal";
    outcome =
      map (service: service.name)
        (init [
          "tty1"
          "ttyS0"
        ]).services;
    expectation = [
      "getty-tty1"
      "getty-ttyS0"
    ];
  }
  {
    name = "a service of agetty starts agetty with the login program of shadow";
    outcome =
      let
        service = head (init [ "tty1" ]).services;
      in
      {
        inherit (service.invocation) program;
        arguments = service_arguments service;
      };
    expectation = {
      program = "${cymenixos.packages.util-linux}/bin/agetty";
      arguments = [
        "--noclear"
        "--keep-baud"
        "--login-program"
        "${cymenixos.packages.shadow}/bin/login"
        "tty1"
        "115200,38400,9600"
        "linux"
      ];
    };
  }
  {
    name = "a serial terminal of agetty is a terminal of type vt100";
    outcome = elemAt (service_arguments (head (init [ "ttyS0" ]).services)) 6;
    expectation = "vt100";
  }
  {
    name = "a virtual terminal of agetty is a terminal of type linux";
    outcome = elemAt (service_arguments (head (init [ "tty2" ]).services)) 6;
    expectation = "linux";
  }
  {
    name = "agetty registers the service login with an empty password accepted";
    outcome = (stack [ "tty1" ]).services;
    expectation = [
      {
        name = "login";
        purpose = "console_login";
        empty_password = true;
        login_record = true;
      }
    ];
  }
  {
    name = "no terminal leaves agetty without a service";
    outcome = length (init [ ]).services;
    expectation = 0;
  }
  {
    name =
      "agetty states no actions of a session, knows no active session,"
      + " creates no runtime directory and manages no seat";
    outcome = removeAttrs (outcome [ "tty1" ]).interface [ "realization" ];
    expectation = {
      actions = null;
      presence = null;
      seats = false;
    };
  }
  {
    name = "agetty without actions of the lid switch, the keys and the idle state yields no error";
    outcome = (outcome [ "tty1" ]).errors;
    expectation = [ ];
  }
  {
    name = "actions of the lid switch, the keys and the idle state are an error at agetty";
    outcome = map error_summary action_errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "actions" ];
      }
    ];
  }
]
