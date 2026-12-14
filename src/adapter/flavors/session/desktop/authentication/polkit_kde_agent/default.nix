{ cymenixos, ... }:
let
  inherit (packages.kdePackages) polkit-kde-agent-1;
  inherit (cymenixos)
    adapter
    packages
    ports
    ;
  inherit (ports.flavors.session) desktop;
  agent_program = "${polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
in
adapter {
  port = desktop.authentication;
  name = "polkit_kde_agent";
  kernel_interfaces = [ "linux" ];
  implementation = _: { interface.agent = agent_program; };
}
