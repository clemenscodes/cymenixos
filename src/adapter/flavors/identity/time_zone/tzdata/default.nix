{ cymenixos, ... }:
let
  inherit (cymenixos.packages) tzdata;
  inherit (cymenixos) adapter ports;
  zone_directory = "/usr/share/zoneinfo";
in
adapter {
  port = ports.flavors.identity.time_zone;
  name = "tzdata";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    {
      interface = { inherit (node) name; };
      interface.realization = {
        root = [
          {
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
          }
        ];
      };
    };
}
