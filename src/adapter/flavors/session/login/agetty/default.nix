{ cymenixos, ... }:
let
  inherit (packages.lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    ;
  terminal_login = cymenixos.linux.terminal_login { inherit cymenixos; };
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
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authentication.stack
  ];
  implementation =
    { node, ... }:
    {
      errors = optional (node.actions != null) action_error;
      interface = {
        actions = null;
        presence = null;
        runtime_directories = "omission";
        seats = "omission";
      };
      contributions = [
        (contribution ports.flavors.startup.init {
          services = map terminal_login.service node.terminals;
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ terminal_login.authentication_service ];
        })
      ];
    };
}
