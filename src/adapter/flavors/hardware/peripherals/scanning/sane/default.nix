{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (cymenixos.packages)
    acl
    coreutils
    mkSaneConfig
    sane-backends
    writeText
    writeTextFile
    ;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (structure) list_field;
  network_configuration = writeTextFile {
    name = "net.conf";
    destination = "/etc/sane.d/net.conf";
    text = "\n\n";
  };
  rule_template = readFile ./foreign_code/99-sane.rules;
  access_rules = writeText "99-sane.rules" (
    replaceStrings [ "@acl@" ] [ "${acl}" ] rule_template
  );
  lock_directory_invocation = process.invocation "${coreutils}/bin/install" [
    "--directory"
    "--group=scanner"
    "--mode=0770"
    "/var/lock/sane"
  ];

in
adapter {
  port = ports.flavors.hardware.peripherals.scanning;
  name = "sane";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "devices"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "sane" {
    backends = list_field type.derivation;
  };
  implementation =
    { settings, ... }:
    let
      backend_packages = [
        sane-backends
        network_configuration
      ]
      ++ settings.backends;
      configuration = mkSaneConfig { paths = backend_packages; };
    in
    {
      interface.realization = {
        devices = [
          {
            rules = {
              derivations = backend_packages;
              files = [ "${access_rules}" ];
            };
          }
        ];
        root = [
          {
            programs = [
              sane-backends
              configuration
            ];
            groups = [
              "scanner"
              "lp"
            ];
            phases.transition = [ lock_directory_invocation ];
            configuration_files = [
              {
                path = "/etc/sane.d";
                source = "${configuration}/etc/sane.d";
              }
            ];
            session_variables = [
              {
                name = "SANE_CONFIG_DIR";
                value = "/etc/sane.d";
              }
              {
                name = "LD_LIBRARY_PATH";
                separator = ":";
                value = "/usr/lib/sane";
              }
            ];
          }
        ];
      };
    };
}
