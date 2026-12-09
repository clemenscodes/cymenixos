{
  platform,
  flake,
}:
{
  name = "consumer";
  machine =
    _walk_flavor:
    platform.load {
      directory = ./machine;
      self = flake;
      extensions = [ ./src/adapter ];
    };
  success_report = "busybox: consumer banner in place";
}
