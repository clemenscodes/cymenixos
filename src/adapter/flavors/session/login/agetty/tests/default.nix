{ cymenixos, ... }:
let
  inherit (builtins) elemAt head length;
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
  node = terminals: {
    inherit terminals;
    actions = null;
  };
  outcome = terminals: agetty.implementation { node = node terminals; };
  contributions = terminals: (outcome terminals).contributions;
  action_node = node [ "tty1" ] // {
    actions = {
      lid_switch = {
        machine = "suspension";
        dock = "inaction";
      };
      keys.power = "power_off";
    };
  };
  action_errors = (agetty.implementation { node = action_node; }).errors;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
  receiver_key = contribution: contribution.receiver.key;
  init = terminals: (head (contributions terminals)).value;
  stack = terminals: (elemAt (contributions terminals) 1).value;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
in
[
  {
    name = "agetty contributes to the init and to the authentication stack";
    outcome = map receiver_key (contributions [ "tty1" ]);
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authentication.stack"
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
      program = "/util-linux/bin/agetty";
      arguments = [
        "--noclear"
        "--keep-baud"
        "--login-program"
        "/shadow/bin/login"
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
        empty_password = "acceptance";
        login_record = "retention";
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
    outcome = (outcome [ "tty1" ]).interface;
    expectation = {
      actions = null;
      presence = null;
      runtime_directories = "omission";
      seats = "omission";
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
