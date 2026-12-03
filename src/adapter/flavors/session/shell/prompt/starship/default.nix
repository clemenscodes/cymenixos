{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib starship writeText;
  inherit (lib) getExe;
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  initialization_template = readFile ./foreign_code/initialization.zsh;
  initialization =
    replaceStrings [ "@starship@" ] [ "${starship}" ]
      initialization_template;
  configuration_template = readFile ./foreign_code/starship.toml;
  rendering = process.invocation (getExe starship) [ "prompt" ];
  palette_template = readFile ./foreign_code/palette.toml;
  terminal_palette = readFile ./foreign_code/terminal_palette.toml;
in
adapter {
  port = shell.prompt;
  name = "starship";
  receivers = [
    shell
    preferences
  ];
  implementation =
    {
      node,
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
      palette_text =
        if theme == null then
          terminal_palette
        else
          cymenixos.appearance.palette_text theme.palette palette_template;
      configuration_text =
        replaceStrings [ "@palettes@" ] [ palette_text ]
          configuration_template;
      configuration = writeText "starship.toml" configuration_text;
    in
    {
      inherit (theme_concern) errors;
      interface = { inherit rendering; };
      contributions = [
        (contribution shell { initialization.body.zsh = initialization; })
        (contribution preferences {
          programs = [ starship ];
          files = [
            {
              path = ".config/starship.toml";
              source = "${configuration}";
            }
          ];
          session.variables = [
            {
              name = "STARSHIP_CONFIG";
              value = "${home}/.config/starship.toml";
            }
          ];
        })
      ];
    };
}
