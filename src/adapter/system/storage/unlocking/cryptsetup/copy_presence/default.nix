{
  coreutils,
  writeShellApplication,
  omission_file,
  retry,
  seconds_text,
}:
let
  inherit (builtins) readFile;
  program = writeShellApplication {
    name = "copy-presence";
    runtimeInputs = [ coreutils ];
    runtimeEnv = {
      OMISSION_FILE = omission_file;
      INTERVAL = seconds_text retry.interval;
      TIME_BOUND = toString retry.time_bound.milliseconds;
    };
    text = readFile ./copy_presence.sh;
  };
in
"${program}/bin/copy-presence"
