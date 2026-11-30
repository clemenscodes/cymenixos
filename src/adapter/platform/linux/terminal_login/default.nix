{ core, packages }:
let
  inherit (builtins) substring;
  inherit (packages) shadow util-linux;
  inherit (core) process;
  terminal_type =
    terminal: if substring 0 4 terminal == "ttyS" then "vt100" else "linux";
in
{
  service = terminal: {
    name = "getty-${terminal}";
    invocation = process.invocation "${util-linux}/bin/agetty" [
      "--noclear"
      "--keep-baud"
      "--login-program"
      "${shadow}/bin/login"
      terminal
      "115200,38400,9600"
      (terminal_type terminal)
    ];
  };
  authentication_service = {
    name = "login";
    empty_password = "acceptance";
    login_record = "retention";
  };
}
