{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) zoxide;
  inherit (core.module_system) adapter contribution;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  template_text = readFile ./foreign_code/initialization.zsh;
  initialization = replaceStrings [ "@zoxide@" ] [ "${zoxide}" ] template_text;
in
adapter {
  port = shell.navigation;
  name = "zoxide";
  receivers = [
    shell
    preferences
  ];
  implementation = _: {
    contributions = [
      (contribution shell { initialization.body.zsh = initialization; })
      (contribution preferences { programs = [ zoxide ]; })
    ];
  };
}
