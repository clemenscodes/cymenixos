{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    filter
    head
    mapAttrs
    readFile
    removeAttrs
    replaceStrings
    ;
  inherit (packages)
    eza
    lib
    oh-my-zsh
    writeText
    zsh-autosuggestions
    zsh-history-substring-search
    zsh-syntax-highlighting
    ;
  inherit (lib)
    concatLists
    groupBy
    mapAttrsToList
    optional
    optionalString
    ;
  inherit (core.module_system)
    adapter
    contribution
    error
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.generation.structures) session_variable;
  inherit (ports) preferences;
  configuration_directory = ".config/zsh";
  default_aliases = {
    hex = "printf '%x\n'";
    dec = "printf '%d\n'";
    sudo = "sudo ";
    ls = "${eza}/bin/eza";
  };
  highlighting_template = readFile ./foreign_code/highlighting.zsh;
  default_plugins = [
    "git"
    "git-flow"
    "colored-man-pages"
    "colorize"
  ];
  history = structure "zsh history" {
    size = field type.integer { default = 10000; };
  };
  environment_template = readFile ./foreign_code/zshenv;
  environment_text =
    replaceStrings [ "@oh_my_zsh@" ] [ "${oh-my-zsh}" ]
      environment_template;
  environment_file = writeText "zshenv" environment_text;
  zshrc_template = readFile ./foreign_code/zshrc;
  history_search = "${zsh-history-substring-search}";
  quotation = text: "'${replaceStrings [ "'" ] [ "'\\''" ] text}'";
  language_texts =
    part: work:
    let
      text = work.initialization.${part}.zsh or null;
    in
    optional (text != null) text;
  initialization_text =
    part: contributions:
    concatStringsSep "\n" (concatMap (language_texts part) contributions);
  record_aliases =
    record:
    let
      alias_entry = name: value: {
        inherit name value;
        contributor = record.path;
      };
    in
    mapAttrsToList alias_entry record.value.aliases;
  alias_errors =
    name: entries:
    let
      reference = head entries;
      difference = entry: entry.value != reference.value;
      collision_error =
        entry:
        error.collision.contribution {
          path = [
            "aliases"
            name
          ];
          contributors = [
            reference.contributor
            entry.contributor
          ];
        };
    in
    map collision_error (filter difference entries);
  entry_name = entry: entry.name;
  alias_value = _: entries: (head entries).value;
  inherit (core.generation) directory_file;
  configuration_file = directory_file configuration_directory;
  highlighting_text =
    theme:
    optionalString (theme != null) (
      core.appearance.palette_text theme.palette highlighting_template
    );
in
adapter {
  port = ports.flavors.session.shell;
  name = "zsh";
  receivers = [ preferences ];
  settings = structure "zsh" {
    package = field type.derivation { default = packages.zsh; };
    aliases = field (type.map type.text) { default = default_aliases; };
    plugins = field (type.list type.text) { default = default_plugins; };
    history = field history { default = { }; };
    variables = field (type.list session_variable) { default = [ ]; };
    initialization = field type.text { default = ""; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      contributions,
      contribution_records,
      ...
    }:
    let
      inherit (settings) package variables;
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
      alias_entries = concatLists (map record_aliases contribution_records);
      alias_groups = groupBy entry_name alias_entries;
      contributed_aliases = mapAttrs alias_value alias_groups;
      contested_groups = removeAttrs alias_groups (attrNames settings.aliases);
      aliases = contributed_aliases // settings.aliases;
      alias_line = name: "alias -- ${name}=${quotation aliases.${name}}";
      alias_names = attrNames aliases;
      alias_lines = concatStringsSep "\n" (map alias_line alias_names);
      body = initialization_text "body" contributions;
      conclusion = initialization_text "conclusion" contributions;
      replacements = {
        "@zsh@" = "${package}";
        "@zsh_autosuggestions@" = "${zsh-autosuggestions}";
        "@plugins@" = concatStringsSep " " settings.plugins;
        "@history_size@" = toString settings.history.size;
        "@highlighting_styles@" = highlighting_text theme;
        "@initializations@" = body;
        "@closing_initializations@" = conclusion;
        "@initialization@" = settings.initialization;
        "@aliases@" = alias_lines;
        "@zsh_syntax_highlighting@" = "${zsh-syntax-highlighting}";
        "@zsh_history_substring_search@" = history_search;
      };
      placeholders = attrNames replacements;
      values = attrValues replacements;
      run_command_text = replaceStrings placeholders values zshrc_template;
      run_commands = writeText "zshrc" run_command_text;
    in
    {
      interface.program = "${package}/bin/zsh";
      errors =
        theme_errors ++ concatLists (mapAttrsToList alias_errors contested_groups);
      contributions = [
        (contribution preferences {
          programs = [ package ];
          session.variables = variables;
          files = [
            {
              path = ".zshenv";
              source = "${./foreign_code/home_zshenv}";
            }
            (configuration_file ".zshenv" "${environment_file}")
            (configuration_file ".zprofile" "${./foreign_code/zprofile}")
            (configuration_file ".zshrc" "${run_commands}")
          ];
          directories = [
            { path = ".cache/oh-my-zsh"; }
            { path = ".local/share/zsh"; }
          ];
        })
      ];
    };
}
