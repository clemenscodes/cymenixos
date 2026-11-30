{ core, platform }:
let
  inherit (builtins) elemAt head length;
  packages = {
    shadow = "/shadow";
    util-linux = "/util-linux";
  };
  agetty = import ../. {
    inherit core packages platform;
    inherit (platform.tree) ports;
  };
  contributions =
    terminals:
    (agetty.implementation { node.terminals = terminals; }).contributions;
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
      "agetty states no actions of a session, knows no active session and"
      + " creates no runtime directory";
    outcome = (agetty.implementation { node.terminals = [ "tty1" ]; }).interface;
    expectation = {
      actions = null;
      presence = null;
      runtime_directories = "omission";
    };
  }
]
