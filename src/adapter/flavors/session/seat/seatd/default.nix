{ cymenixos, ... }:
let
  inherit (packages) coreutils;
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
  service =
    package:
    let
      daemon_program = "${package}/bin/seatd";
    in
    {
      name = "seatd";
      log.name = "seatd";
      readiness = {
        variant = "probe";
        probe = socket_probe;
      };
      invocation = process.invocation daemon_program [
        "-g"
        group_realization.group
        "-l"
        "info"
      ];
    };
  management_error = error.mismatch.type {
    path = [ "adapter" ];
    expectation = "a login that manages no seat, such as agetty";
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
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (dependencies) login;
      management = login != null && login.seats == "management";
      outcome = {
        contributions = [
          (contribution ports.flavors.startup.init {
            services = [ (service settings.package) ];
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
