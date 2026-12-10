{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) getExe optional;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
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
      cymenixos.appearance.palette_text theme.palette theme_template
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
      inherit (theme_concern) errors;
      interface.default = node.default_client == entries.adapter;
      interface.application = {
        command = getExe client;
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution shell {
          aliases.g = "lazygit";
          initialization.body.zsh = readFile ./foreign_code/initialization.zsh;
        })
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
