{ machine_run, platform }:
let
  machine = platform.load ./machine {
    extensions = [ ./src/adapter ];
  };
in
machine_run.gate {
  name = "consumer";
  inherit machine;
  report_tag = "consumer";
  success_report = "consumer: banner in place";
}
