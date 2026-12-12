{ cymenixos, ... }:
let
  inherit (cymenixos.packages) tzdata;
  inherit (cymenixos) adapter contribution ports;
  zone_directory = "/usr/share/zoneinfo";
in
adapter {
  port = ports.flavors.identity.time_zone;
  name = "tzdata";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    {
      interface = { inherit (node) name; };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ tzdata.out ];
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
