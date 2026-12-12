{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (packages) coreutils;
  inherit (packages.lib) optionals;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    permission
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  group_realization = {
    resource_name = permission.resources.seat.name;
    actions = [ "use" ];
    group = "seat";
  };
  socket_path = "/run/seatd.sock";
  socket_probe = process.invocation "${coreutils}/bin/test" [
    "-S"
    socket_path
  ];
  level_names = {
    silence = "silent";
    error = "error";
    information = "info";
    debugging = "debug";
  };
  log = structure "seatd log" {
    level = field (type.option (type.enumeration (attrNames level_names))) {
      default = null;
    };
  };
  level_arguments =
    level:
    optionals (level != null) [
      "-l"
      level_names.${level}
    ];
  service =
    settings:
    let
      daemon_program = "${settings.package}/bin/seatd";
      group_arguments = [
        "-g"
        group_realization.group
      ];
    in
    {
      name = "seatd";
      log.name = "seatd";
      readiness = {
        variant = "probe";
        probe = socket_probe;
      };
      invocation = process.invocation daemon_program (
        group_arguments ++ level_arguments settings.log.level
      );
    };
  management_error = error.mismatch.type {
    path = [ "adapter" ];
    expectation = "a login whose interface states the omission of its seats";
    finding = "a login that manages the seats itself, a second manager";
  };
in
adapter {
  port = ports.flavors.session.seat;
  name = "seatd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.base.hierarchy
  ];
  settings = structure "seatd" {
    package = field type.derivation { default = packages.seatd; };
    log = field log { default = { }; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (dependencies) login;
      management = login != null && login.seats == "management";
      outcome = {
        contributions = [
          (contribution ports.flavors.startup.init {
            services = [ (service settings) ];
          })
          (contribution ports.flavors.security.authorization {
            realizations = [ group_realization ];
          })
          (contribution ports.flavors.base.hierarchy {
            groups = [ group_realization.group ];
          })
        ];
      };
    in
    if management then { errors = [ management_error ]; } else outcome;
}
