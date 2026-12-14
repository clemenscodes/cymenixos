{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) getExe;
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) shell;
  initialization_template = readFile ./foreign_code/initialization.zsh;
  configuration_template = readFile ./foreign_code/starship.toml;
  palette_template = readFile ./foreign_code/palette.toml;
  terminal_palette = readFile ./foreign_code/terminal_palette.toml;
in
adapter {
  port = shell.prompt;
  name = "starship";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "shell"
    "home"
  ];
  settings = structure "starship" {
    package = field type.derivation { default = packages.starship; };
    configuration = field type.text { default = ""; };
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
      starship = settings.package;
      initialization =
        replaceStrings [ "@starship@" ] [ "${starship}" ]
          initialization_template;
      rendering = process.invocation (getExe starship) [ "prompt" ];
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
        replaceStrings
          [ "@configuration@" "@palettes@" ]
          [ settings.configuration palette_text ]
          configuration_template;
      configuration = writeText "starship.toml" configuration_text;
    in
    {
      inherit (theme_concern) errors;
      interface = {
        inherit rendering;
        realization = {
          shell = [ { initialization.body.z_shell = initialization; } ];
          home = [
            {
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
            }
          ];
        };
      };
    };
}
