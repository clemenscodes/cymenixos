{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) man-db writeText;
  inherit (core.module_system) adapter contribution;
  configuration = writeText "man_db.conf" ''
    MANPATH_MAP /usr/bin /usr/share/man
  '';
in
adapter {
  port = ports.flavors.base.manual_pages;
  name = "man_db";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.base.hierarchy {
        programs = [ man-db ];
        package_outputs = [ "man" ];
        configuration_files = [
          {
            path = "/etc/man_db.conf";
            source = "${configuration}";
          }
        ];
      })
    ];
  };
}
