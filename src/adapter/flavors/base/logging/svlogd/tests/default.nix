{ cymenixos, ... }:
let
  inherit (builtins) map match;
  inherit (cymenixos) filling;
  logging = import ../.. { inherit cymenixos; };
  adapter = import ../. {
    cymenixos = cymenixos // {
      ports.flavors.base.logging = logging;
    };
  };
  outcome = adapter.implementation { };
  inherit (outcome.interface) recorder;
  argument_text = argument: argument.text;
  svlogd_pattern = "/nix/store/[a-z0-9]+-runit-[0-9.]+/bin/svlogd";
in
[
  {
    name = "svlogd has no setting";
    outcome = filling {
      type = adapter.settings;
      value = { };
    };
    expectation = { };
  }
  {
    name = "svlogd contributes to no port";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "the recorder of the logging is svlogd of runit";
    outcome = match svlogd_pattern recorder.program;
    expectation = [ ];
  }
  {
    name = "svlogd stamps every line with its time in a form people read";
    outcome = map argument_text recorder.arguments;
    expectation = [ "-tt" ];
  }
  {
    name = "svlogd keeps the log of every service below the logs of the system";
    outcome = outcome.interface.directory;
    expectation = "/var/log";
  }
]
