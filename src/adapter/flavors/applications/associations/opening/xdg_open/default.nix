{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (packages) lib xdg-utils;
  inherit (lib) optional;
  inherit (structure) field;
  portal_variable = {
    name = "NIXOS_XDG_OPEN_USE_PORTAL";
    value = "1";
  };
in
adapter {
  port = ports.flavors.applications.associations.opening;
  name = "xdg_open";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  settings = structure "xdg_open" {
    package = field type.derivation { default = xdg-utils; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (settings) package;
      portal_route = node.route == "portal";
      variables = optional portal_route portal_variable;
    in
    {
      interface.program = "${package}/bin/xdg-open";
      interface.realization.home = [
        {
          programs = [ package ];
          session = { inherit variables; };
        }
      ];
    };
}
