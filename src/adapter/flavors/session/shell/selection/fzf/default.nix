{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (packages)
    coreutils
    lib
    ripgrep
    writeShellApplication
    ;
  inherit (lib) optional;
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
  script_names = {
    key_bindings = "key-bindings.zsh";
    completion = "completion.zsh";
  };
  integration = type.enumeration (attrNames script_names);
  template_text = readFile ./foreign_code/initialization.zsh;
  source_template = readFile ./foreign_code/source.zsh;
  color_template = readFile ./foreign_code/colors.txt;
  initialization =
    fzf: integrations:
    let
      source_text =
        stated_integration:
        replaceStrings
          [ "@fzf@" "@script@" ]
          [
            "${fzf}"
            script_names.${stated_integration}
          ]
          source_template;
      sources = concatStringsSep "" (map source_text integrations);
    in
    if integrations == [ ] then
      null
    else
      replaceStrings [ "@sources@\n" ] [ sources ] template_text;
in
adapter {
  port = shell.selection;
  name = "fzf";
  receivers = [
    shell
    preferences
  ];
  settings = structure "fzf" {
    package = field type.derivation { default = packages.fzf; };
    integrations = field (type.list integration) { default = [ ]; };
    options = field (type.list type.text) { default = [ ]; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      dependencies,
      ...
    }:
    let
      fzf = settings.package;
      file_picker = writeShellApplication {
        name = "fzf-files";
        runtimeInputs = [ fzf ];
        text = readFile ./file_picker.sh;
      };
      line_picker = writeShellApplication {
        name = "fzf-lines";
        runtimeInputs = [
          fzf
          ripgrep
          coreutils
        ];
        text = readFile ./line_picker.sh;
      };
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
      color_options = optional (theme != null) "--color ${color_text}";
      default_options = color_options ++ settings.options;
      option_variable = {
        name = "FZF_DEFAULT_OPTS";
        value = concatStringsSep " " default_options;
      };
      option_variables = optional (default_options != [ ]) option_variable;
    in
    {
      inherit (theme_concern) errors;
      interface = {
        pickers = {
          files = "${file_picker}/bin/fzf-files";
          lines = "${line_picker}/bin/fzf-lines";
        };
        default = node.default_selector == entries.adapter;
      };
      contributions = [
        (contribution shell {
          initialization.body.zsh = initialization fzf settings.integrations;
        })
        (contribution preferences {
          programs = [ fzf ];
          session.variables = option_variables;
        })
      ];
    };
}
