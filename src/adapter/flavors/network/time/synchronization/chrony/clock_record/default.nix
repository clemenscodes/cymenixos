{ coreutils, writeShellApplication }:
let
  inherit (builtins) readFile;
  interval_seconds = 60;
  delay_seconds = 10;
in
{
  directory = "/var/lib/clock";
  recording = writeShellApplication {
    name = "clock-recording";
    runtimeInputs = [ coreutils ];
    runtimeEnv.INTERVAL_SECONDS = toString interval_seconds;
    text = readFile ./recording.sh;
  };
  restoration = writeShellApplication {
    name = "clock-restoration";
    runtimeInputs = [ coreutils ];
    runtimeEnv.MARGIN_SECONDS = toString (interval_seconds + delay_seconds);
    text = readFile ./restoration.sh;
  };
}
