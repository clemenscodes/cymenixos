{ cymenixos, ... }:
let
  inherit (packages.lib) optional;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  terminal_login = cymenixos.tree.families."flavors/session/login/terminal";
  login_service = terminal_login.authentication_service // {
    purpose = "console_login";
  };
  action_error = error.mismatch.type {
    path = [ "actions" ];
    expectation =
      "no actions of the lid switch, the keys and the idle state, "
      + "which agetty cannot realize";
    finding = "actions of the lid switch, the keys and the idle state";
  };
in
adapter {
  port = ports.flavors.session.login;
  name = "agetty";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "authentication"
  ];
  required_realizations = [ "authentication" ];
  settings = structure "agetty" {
    terminals = structure.field (type.list type.text) {
      default = [ "tty1" ];
    };
  };
  implementation =
    { node, settings, ... }:
    {
      errors = optional (node.actions != null) action_error;
      interface = {
        actions = null;
        presence = null;
        seats = false;
        realization = {
          services = [ { services = map terminal_login.service settings.terminals; } ];
          authentication = [ { services = [ login_service ]; } ];
        };
      };
    };
}
