{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages)
    acl
    coreutils
    mkSaneConfig
    sane-backends
    writeText
    writeTextFile
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) list_field;
  inherit (core) process;
  network_configuration = writeTextFile {
    name = "net.conf";
    destination = "/etc/sane.d/net.conf";
    text = "\n\n";
  };
  rule_template = readFile ./foreign_code/99-sane.rules;
  access_rules = writeText "99-sane.rules" (
    replaceStrings [ "@acl@" ] [ "${acl}" ] rule_template
  );
  lock_directory = process.invocation "${coreutils}/bin/install" [
    "--directory"
    "--group=scanner"
    "--mode=0770"
    "/var/lock/sane"
  ];
  lock_step = process.step "scanner_locks" lock_directory {
    predecessors = [
      "activation"
      "lock_directory"
    ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.scanning;
  name = "sane";
  receivers = [
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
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
      contributions = [
        (contribution ports.flavors.hardware.devices {
          rules = {
            derivations = backend_packages;
            files = [ "${access_rules}" ];
          };
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            sane-backends
            configuration
          ];
          groups = [
            "scanner"
            "lp"
          ];
          steps.transition = [ lock_step ];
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
        })
      ];
    };
}
