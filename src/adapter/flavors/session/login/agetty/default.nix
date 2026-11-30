{
  core,
  ports,
  packages,
  platform,
  ...
}:
let
  inherit (core.module_system) adapter contribution;
  terminal_login = platform.terminal_login { inherit core packages; };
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
      interface = {
        actions = null;
        presence = null;
        runtime_directories = "omission";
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
