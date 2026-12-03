{ cymenixos }:
let
  terminal_login = import ../. {
    cymenixos = cymenixos // {
      packages = {
        shadow = "/shadow";
        util-linux = "/util-linux";
      };
    };
  };
  argument_text = argument: argument.text;
  service_record = terminal: {
    inherit (terminal_login.service terminal) name;
    arguments = map argument_text (terminal_login.service terminal)
    .invocation.arguments;
  };
in
[
  {
    name = "a serial terminal runs agetty as a terminal of type vt100";
    outcome = service_record "ttyS0";
    expectation = {
      name = "getty-ttyS0";
      arguments = [
        "--noclear"
        "--keep-baud"
        "--login-program"
        "/shadow/bin/login"
        "ttyS0"
        "115200,38400,9600"
        "vt100"
      ];
    };
  }
  {
    name = "a virtual terminal runs agetty as a terminal of type linux";
    outcome = (service_record "tty1").arguments;
    expectation = [
      "--noclear"
      "--keep-baud"
      "--login-program"
      "/shadow/bin/login"
      "tty1"
      "115200,38400,9600"
      "linux"
    ];
  }
  {
    name = "the login of a terminal accepts an empty password and keeps its record";
    outcome = terminal_login.authentication_service;
    expectation = {
      name = "login";
      empty_password = "acceptance";
      login_record = "retention";
    };
  }
]
