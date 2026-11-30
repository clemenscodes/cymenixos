{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) fzf lib;
  inherit (lib) optional;
  inherit (core.module_system) adapter contribution;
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
      theme = core.concern.binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      color_text = core.appearance.palette_text theme.palette color_template;
      color_variable = {
        name = "FZF_DEFAULT_OPTS";
        value = "--color ${color_text}";
      };
      color_variables = optional (theme != null) color_variable;
    in
    {
      errors = theme_errors;
      contributions = [
        (contribution shell { initialization.body.zsh = initialization; })
        (contribution preferences {
          programs = [ fzf ];
          session.variables = color_variables;
        })
      ];
    };
}
