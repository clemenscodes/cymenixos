{
  emulation,
  platform,
  flake,
}:
let
  machine = platform.load {
    directory = ./machine;
    self = flake;
    extensions = [ ./src/adapter ];
  };
in
emulation.gate {
  name = "consumer";
  inherit machine;
  report_tag = "consumer";
  success_report = "busybox: consumer: banner in place";
}
