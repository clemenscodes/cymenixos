{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) getExe optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (core.concern) binding;
  configuration_path = ".config/lazygit/config.yml";
  template = readFile ./foreign_code/config.yml;
  theme_template = readFile ./foreign_code/theme.yml;
  lazygit_packages = structure "lazygit packages" {
    client = field type.derivation { default = packages.lazygit; };
    comparison = field type.derivation { default = packages.difftastic; };
  };
  configuration_variable = home: theme_file: {
    name = "LG_CONFIG_FILE";
    value = "${theme_file},${home}/${configuration_path}";
  };
  theme_configuration =
    theme:
    writeText "theme.yml" (
      core.appearance.palette_text theme.palette theme_template
    );
in
adapter {
  port = ports.flavors.applications.development.version_control.clients;
  name = "lazygit";
  receivers = [
    preferences
    shell
  ];
  settings = structure "lazygit" {
    packages = field lazygit_packages { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      home = account_home entries.user;
      theme = binding {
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
      inherit (settings.packages) client comparison;
      configuration_variables = optional (theme != null) (
        configuration_variable home "${theme_configuration theme}"
      );
      configuration_text =
        replaceStrings [ "@difftastic@" ] [ "${comparison}" ]
          template;
      configuration = writeText "config.yml" configuration_text;
    in
    {
      errors = theme_errors;
      interface = {
        command = getExe client;
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution shell { aliases.g = "lazygit"; })
        (contribution preferences {
          programs = [ client ];
          files = [
            {
              path = configuration_path;
              source = "${configuration}";
            }
          ];
          session.variables = configuration_variables;
        })
      ];
    };
}
