{ core, packages, ... }:
let
  inherit (builtins)
    concatStringsSep
    head
    length
    tail
    ;
  inherit (core) process;
  inherit (packages) lib;
  inherit (lib) hasInfix splitString;
  invocation_program = import ../. {
    inherit packages;
    inherit (core) process;
  };
  mount = process.invocation "/bin/mount" [
    "--types"
    "tmpfs"
    "a b"
  ];
  device_test = process.invocation "/bin/test" [ "/dev/vda" ] // {
    retry = {
      interval.milliseconds = 250;
      time_bound.milliseconds = 15000;
    };
  };
  activation = {
    program = "/bin/cymenixos";
    arguments = [
      (process.argument.text "activate")
      (process.argument.kernel_parameter "init")
    ];
  };
  text = invocation_program.text {
    name = "activation";
    invocations = [
      mount
      device_test
      activation
    ];
    handoff = process.invocation "/bin/runit" [ ] // {
      environment.PATH = "/usr/bin";
    };
    rescue = process.invocation "/bin/sh" [ ];
  };
  remainder =
    fragment: stated_text:
    let
      parts = splitString fragment stated_text;
    in
    if length parts < 2 then null else concatStringsSep fragment (tail parts);
  order_presence =
    fragments: stated_text:
    if fragments == [ ] then
      true
    else
      let
        rest = remainder (head fragments) stated_text;
      in
      rest != null && order_presence (tail fragments) rest;
  omission_text = invocation_program.text {
    name = "switch";
    invocations = [
      mount
      (process.invocation "/bin/thresholds" [ ] // { necessity = "none"; })
    ];
  };
  bare_text = invocation_program.text {
    name = "stage";
    invocations = [ mount ];
  };
in
[
  {
    name = "a program runs its invocations in the order of its list and hands off at its end";
    outcome = order_presence [
      "if /bin/mount --types tmpfs 'a b'; then"
      "if retried_invocation 0.25 15000 /bin/test /dev/vda; then"
      "if /bin/cymenixos activate \"$kernel_parameter_init\"; then"
      "if exec /nix/store/"
      "-coreutils-"
      "/bin/env 'PATH=/usr/bin' /bin/runit; then"
    ] text;
    expectation = true;
  }
  {
    name =
      "an invocation that fails names the program and its status and hands over to the"
      + " rescue";
    outcome = {
      report = hasInfix "printf 'error: %s: %s ended with status %s\\n' activation" text;
      rescue = hasInfix "exec /bin/sh\n" text;
      description = hasInfix "error_report \"$?\" '/bin/cymenixos activate <init>'" text;
    };
    expectation = {
      report = true;
      rescue = true;
      description = true;
    };
  }
  {
    name =
      "a program reads a parameter of the kernel right before the invocation that needs it,"
      + " after the invocations before it, which may mount the file system of the processes";
    outcome = order_presence [
      "if /bin/mount"
      "if kernel_parameter_init=\"$(kernel_parameter_value init)\"; then"
      "if /bin/cymenixos activate"
    ] text;
    expectation = true;
  }
  {
    name =
      "a program without a retry, a parameter of the kernel or a rescue states none of"
      + " their functions and ends with the status of its failed invocation";
    outcome = {
      retry = hasInfix "retried_invocation" bare_text;
      parameter = hasInfix "kernel_parameter" bare_text;
      ending_presence = hasInfix ">&2\n  exit \"$1\"\n" bare_text;
    };
    expectation = {
      retry = false;
      parameter = false;
      ending_presence = true;
    };
  }
  {
    name = "only an invocation without necessity goes on after its error";
    outcome = {
      omission = hasInfix "omission_report \"$?\" /bin/thresholds" omission_text;
      error = hasInfix "error_report \"$?\" '/bin/mount" omission_text;
      ending = hasInfix "\"$omission_count\" -gt 0" omission_text;
      bare_omission = hasInfix "omission" bare_text;
    };
    expectation = {
      omission = true;
      error = true;
      ending = true;
      bare_omission = false;
    };
  }
  {
    name = "a program measures its time without the clock";
    outcome = hasInfix "EPOCH" text;
    expectation = false;
  }
]
