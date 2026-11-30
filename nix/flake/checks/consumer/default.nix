{ machine_run, platform }:
let
  consumer_platform = platform.extension [ ./src/adapter ];
  banner_text = "[CONSUMER] the banner of the consumer is in place";
  origin = "its own src";
  boot_report = "a consumer booted with a port and an adapter from ${origin}.";
  machine = consumer_platform.machine {
    inherit (machine_run) system;
    flavors = {
      default_flavor = "console";
      console = machine_run.console_flavor // {
        banner = {
          adapter = "console";
          text = banner_text;
        };
      };
    };
  };
in
machine_run.gate {
  name = "consumer";
  inherit machine;
  report_tag = "CONSUMER";
  success_report = "\\[CONSUMER\\] the banner of the consumer is in place";
  success_commands = ''
    echo "[CONSUMER] ${boot_report}"
  '';
}
