{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages.lib) optionalString;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  template_text = readFile ./foreign_code/initialization.zsh;
in
adapter {
  port = shell.navigation;
  name = "zoxide";
  receivers = [
    shell
    preferences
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
      contributions = [
        (contribution shell { initialization.body.zsh = initialization; })
        (contribution preferences { programs = [ zoxide ]; })
      ];
    };
}
