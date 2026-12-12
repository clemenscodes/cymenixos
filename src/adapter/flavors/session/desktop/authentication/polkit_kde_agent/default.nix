{ cymenixos, ... }:
let
  inherit (packages.kdePackages) polkit-kde-agent-1;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (ports.flavors.session) desktop;
  agent_program = "${polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
in
adapter {
  port = desktop.authentication;
  name = "polkit_kde_agent";
  receivers = [ desktop ];
  settings = structure "polkit_kde_agent" {
    passphrase_prompt = structure.field type.derivation {
      default = packages.pinentry-qt;
    };
  };
  implementation =
    { settings, ... }:
    {
      interface = { inherit (settings) passphrase_prompt; };
      contributions = [
        (contribution desktop { start_commands = [ agent_program ]; })
      ];
    };
}
