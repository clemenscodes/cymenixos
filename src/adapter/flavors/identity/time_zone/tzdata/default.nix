{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) tzdata;
  inherit (core.module_system) adapter contribution;
  zone_directory = "/usr/share/zoneinfo";
in
adapter {
  port = ports.flavors.identity.time_zone;
  name = "tzdata";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ tzdata ];
          session_variables = [
            {
              name = "TZDIR";
              value = zone_directory;
            }
          ];
          links = [
            {
              path = "/etc/localtime";
              target = "${zone_directory}/${node.name}";
            }
          ];
        })
      ];
    };
}
