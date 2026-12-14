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
    writeShellApplication
    ;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) shell;
  script_names = {
    key_bindings = "key-bindings.zsh";
    completion = "completion.zsh";
  };
  integration = type.enumeration (attrNames script_names);
  inherit (cymenixos.selection) default_interface;
  template_text = readFile ./foreign_code/initialization.zsh;
  line_template = readFile ./line_picker.sh;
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "shell"
    "home"
  ];
  dependencies.searchers = type.map (
    type.adapter ports.flavors.applications.text.search
  );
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
      searcher = default_interface dependencies.searchers;
      line_picker =
        listing:
        writeShellApplication {
          name = "fzf-lines";
          runtimeInputs = [
            fzf
            coreutils
          ];
          text = replaceStrings [ "@line_listing@" ] [ listing ] line_template;
        };
      line_program =
        if searcher == null then
          null
        else
          "${line_picker searcher.line_listing}/bin/fzf-lines";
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
          lines = line_program;
        };
        program = "${fzf}/bin/fzf";
        default_selector = node.default_selector == entries.adapter;
        realization = {
          shell = [
            {
              initialization.body.z_shell = initialization fzf settings.integrations;
            }
          ];
          home = [
            {
              programs = [ fzf ];
              session.variables = option_variables;
            }
          ];
        };
      };
    };
}
