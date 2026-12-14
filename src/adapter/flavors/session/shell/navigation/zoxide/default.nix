{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages.lib) optionalString;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) shell;
  template_text = readFile ./foreign_code/initialization.zsh;
in
adapter {
  port = shell.navigation;
  name = "zoxide";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "shell"
    "home"
  ];
  settings = structure "zoxide" {
    package = field type.derivation { default = packages.zoxide; };
    command = field (type.option type.text) { default = null; };
  };
  implementation =
    { settings, ... }:
    let
      zoxide = settings.package;
      inherit (settings) command;
      arguments = optionalString (command != null) " --cmd ${command}";
      initialization =
        replaceStrings [ "@zoxide@" "@arguments@" ] [ "${zoxide}" arguments ]
          template_text;
    in
    {
      interface = {
        program = "${zoxide}/bin/zoxide";
        realization = {
          shell = [ { initialization.body.z_shell = initialization; } ];
          home = [ { programs = [ zoxide ]; } ];
        };
      };
    };
}
