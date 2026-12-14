{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.packages) man-db writeText;
  configuration = writeText "man_db.conf" ''
    MANPATH_MAP /usr/bin /usr/share/man
  '';
in
adapter {
  port = ports.flavors.base.manual_pages;
  name = "man_db";
  kernel_interfaces = [ "linux" ];
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  implementation = _: {
    interface.realization.root = [
      {
        programs = [ man-db ];
        package_outputs = [ "man" ];
        configuration_files = [
          {
            path = "/etc/man_db.conf";
            source = "${configuration}";
          }
        ];
      }
    ];
  };
}
