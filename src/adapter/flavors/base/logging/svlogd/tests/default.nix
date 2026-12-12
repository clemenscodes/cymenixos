{ cymenixos, ... }:
let
  inherit (builtins) head match;
  inherit (cymenixos) filling;
  logging = import ../.. { inherit cymenixos; };
  script_program =
    attributes:
    let
      program = cymenixos.packages.writeShellApplication attributes;
    in
    {
      inherit (program) name text;
      outPath = "script:${program.text}";
    };
  adapter = import ../. {
    cymenixos = cymenixos // {
      ports.flavors.base.logging = logging;
      packages = cymenixos.packages // {
        writeShellApplication = script_program;
      };
    };
  };
  logging_node =
    value:
    filling {
      type = logging.settings;
      inherit value;
    };
  svlogd_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  outcome =
    node_value: settings_value:
    adapter.implementation {
      node = logging_node node_value;
      settings = svlogd_settings settings_value;
    };
  plain_outcome = outcome { } { };
  recorder_text =
    result:
    head (match "script:(.*)/bin/log-recorder" result.interface.recorder.program);
  plain_text = recorder_text plain_outcome;
  presence = pattern: text: match pattern text != null;
in
[
  {
    name = "svlogd stamps no line by default, as svlogd itself";
    outcome = svlogd_settings { };
    expectation.timestamps = "omission";
  }
  {
    name = "svlogd contributes to no port";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "the recorder hands the directory it receives to svlogd of runit";
    outcome = {
      arguments = plain_outcome.interface.recorder.arguments;
      handoff = presence ".*\nexec svlogd +\"\\$log_directory\"\n.*" plain_text;
    };
    expectation = {
      arguments = [ ];
      handoff = true;
    };
  }
  {
    name = "a log without a declared rotation rotates as svlogd itself and keeps no config";
    outcome = presence ".*\nrm --force \"\\$log_directory/config\"\n.*" plain_text;
    expectation = true;
  }
  {
    name = "svlogd stamps every line with the declared form of its time";
    outcome = presence ".*\nexec svlogd -tt \"\\$log_directory\"\n.*" (
      recorder_text (outcome { } { timestamps = "readable_text"; })
    );
    expectation = true;
  }
  {
    name = "a declared rotation reaches the config of svlogd";
    outcome =
      presence ".*\nprintf '%s\\\\n' s2000000 n4 > \"\\$log_directory/config\"\n.*"
        (
          recorder_text (
            outcome {
              rotation = {
                size.bytes = 2000000;
                count = 4;
              };
            } { }
          )
        );
    expectation = true;
  }
  {
    name = "svlogd keeps the log of every service below the logs of the system by default";
    outcome = plain_outcome.interface.directory;
    expectation = "/var/log";
  }
  {
    name = "svlogd keeps the logs in the declared directory";
    outcome = (outcome { directory = "/srv/log"; } { }).interface.directory;
    expectation = "/srv/log";
  }
]
