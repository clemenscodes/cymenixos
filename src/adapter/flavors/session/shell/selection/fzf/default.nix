{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) fzf lib;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  template_text = readFile ./foreign_code/initialization.zsh;
  initialization = replaceStrings [ "@fzf@" ] [ "${fzf}" ] template_text;
  color_template = readFile ./foreign_code/colors.txt;
in
adapter {
  port = shell.selection;
  name = "fzf";
  receivers = [
    shell
    preferences
  ];
  implementation =
    { node, dependencies, ... }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      color_text = cymenixos.appearance.palette_text theme.palette color_template;
      color_variable = {
        name = "FZF_DEFAULT_OPTS";
        value = "--color ${color_text}";
      };
      color_variables = optional (theme != null) color_variable;
    in
    {
      inherit (theme_concern) errors;
      contributions = [
        (contribution shell { initialization.body.zsh = initialization; })
        (contribution preferences {
          programs = [ fzf ];
          session.variables = color_variables;
        })
      ];
    };
}
