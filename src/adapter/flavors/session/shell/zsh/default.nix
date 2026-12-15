{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    dirOf
    filter
    head
    mapAttrs
    readFile
    removeAttrs
    replaceStrings
    ;
  inherit (packages)
    lib
    oh-my-zsh
    writeText
    zsh-autosuggestions
    zsh-history-substring-search
    zsh-syntax-highlighting
    ;
  inherit (lib)
    concatLists
    elem
    getAttrFromPath
    groupBy
    mapAttrsToList
    optional
    optionalString
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.generation.structures) session_variable;
  configuration_directory = ".config/zsh";
  foreign_text = name: readFile (./foreign_code + "/${name}");
  highlighting_template = foreign_text "highlighting.zsh";
  strategy_names = {
    history = "history";
    completion = "completion";
    previous_command_match = "match_prev_cmd";
  };
  highlighter_names = [
    "main"
    "brackets"
    "pattern"
    "regexp"
    "cursor"
    "root"
    "line"
  ];
  suggestions = structure "zsh suggestions" {
    strategies = field (type.list (type.enumeration (attrNames strategy_names))) {
      default = [ "history" ];
    };
  };
  highlighting = structure "zsh highlighting" {
    highlighters = field (type.list (type.enumeration highlighter_names)) {
      default = [ "main" ];
    };
  };
  framework = structure "zsh framework" {
    package = field type.derivation { default = oh-my-zsh; };
    plugins = field (type.list type.text) { default = [ ]; };
  };
  search_keys = structure "zsh history search keys" {
    previous_match = field type.text { default = "^[[A"; };
    next_match = field type.text { default = "^[[B"; };
  };
  history_search = structure "zsh history search" {
    keys = field search_keys { default = { }; };
  };
  history = structure "zsh history" {
    file = field (type.option type.text) { default = null; };
    search = field (type.option history_search) { default = null; };
  };
  initialization = structure "zsh initialization" {
    login = field type.text { default = ""; };
    opening = field type.text { default = ""; };
    body = field type.text { default = ""; };
  };
  quotation = text: "'${replaceStrings [ "'" ] [ "'\\''" ] text}'";
  language = "z_shell";
  initialization_parts = [
    "body"
    "conclusion"
  ];
  language_texts =
    part: work:
    let
      text = work.initialization.${part}.${language} or null;
    in
    optional (text != null) text;
  text_presence = texts: name: texts.${name} != null;
  stated_languages = texts: filter (text_presence texts) (attrNames texts);
  language_errors =
    record:
    let
      part_errors =
        part:
        let
          texts = record.value.initialization.${part};
          languages = stated_languages texts;
          language_absence = languages != [ ] && !(text_presence texts language);
        in
        optional language_absence (
          error.mismatch.type {
            path = record.path ++ [
              "initialization"
              part
            ];
            expectation = "a text in the language ${language} of the shell";
            finding = "texts in ${concatStringsSep ", " languages}";
          }
        );
    in
    concatMap part_errors initialization_parts;
  initialization_text =
    part: shell_values:
    concatStringsSep "\n" (concatMap (language_texts part) shell_values);
  alias_roles = cymenixos.applications.roles (
    removeAttrs ports.flavors.session.shell.dependencies [ "theme" ]
  );
  adapter_aliases =
    role: adapter_name: interface:
    let
      alias_entry = name: value: {
        inherit name value;
        provider = role.path ++ [ adapter_name ];
      };
    in
    mapAttrsToList alias_entry interface.aliases;
  role_aliases =
    dependencies: role:
    concatLists (
      mapAttrsToList (adapter_aliases role) (getAttrFromPath role.path dependencies)
    );
  alias_errors =
    name: entries:
    let
      reference = head entries;
      difference = entry: entry.value != reference.value;
      collision_error =
        entry:
        error.collision.offer {
          path = [
            "aliases"
            name
          ];
          providers = [
            reference.provider
            entry.provider
          ];
        };
    in
    map collision_error (filter difference entries);
  entry_name = entry: entry.name;
  alias_value = _: entries: (head entries).value;
  inherit (cymenixos.generation) directory_file;
  configuration_file = directory_file configuration_directory;
  suggestions_text =
    stated_suggestions:
    let
      strategy_name = strategy: strategy_names.${strategy};
      strategies = map strategy_name stated_suggestions.strategies;
    in
    replaceStrings
      [ "@zsh_autosuggestions@" "@strategies@" ]
      [ "${zsh-autosuggestions}" (concatStringsSep " " strategies) ]
      (foreign_text "suggestions.zsh");
  completion_text =
    stated_framework:
    if stated_framework == null then
      foreign_text "completion.zsh"
    else
      replaceStrings
        [ "@plugins@" ]
        [
          (concatStringsSep " " stated_framework.plugins)
        ]
        (foreign_text "framework.zsh");
  framework_variables =
    stated_framework:
    optionalString (stated_framework != null) (
      replaceStrings [ "@oh_my_zsh@" ] [ "${stated_framework.package}" ] (
        foreign_text "framework_variables.zsh"
      )
    );
  history_size_text =
    size:
    optionalString (size != null) ''
      HISTSIZE="${toString size}"
      SAVEHIST="${toString size}"'';
  history_file_text =
    file:
    optionalString (file != null) (
      replaceStrings [ "@history_file@" ] [ file ] (foreign_text "history_file.zsh")
    );
  option_line = name: "setopt ${name}";
  stated_option = name: presence: if presence then name else "NO_${name}";
  history_option_text =
    stated_history:
    let
      exclusion = name: elem name stated_history.exclusions;
      options = [
        (stated_option "SHARE_HISTORY" (stated_history.scope == "account"))
        (stated_option "HIST_IGNORE_DUPS" (exclusion "consecutive_duplicate"))
        (stated_option "HIST_IGNORE_SPACE" (exclusion "space_prefix"))
      ];
    in
    concatStringsSep "\n" (map option_line options);
  key_map_lines = {
    emacs = "bindkey -e";
    vi = "bindkey -v";
  };
  key_map_text =
    key_map: optionalString (key_map != null) key_map_lines.${key_map};
  highlighting_text =
    stated_highlighting:
    optionalString (stated_highlighting != null) (
      replaceStrings
        [ "@zsh_syntax_highlighting@" "@highlighters@" ]
        [
          "${zsh-syntax-highlighting}"
          (concatStringsSep " " stated_highlighting.highlighters)
        ]
        (foreign_text "highlighting_source.zsh")
    );
  highlighting_styles =
    stated_highlighting: theme:
    optionalString (stated_highlighting != null && theme != null) (
      cymenixos.appearance.palette_text theme.palette highlighting_template
    );
  history_search_text =
    search:
    optionalString (search != null) (
      replaceStrings
        [
          "@zsh_history_substring_search@"
          "@previous_match@"
          "@next_match@"
        ]
        [
          "${zsh-history-substring-search}"
          search.keys.previous_match
          search.keys.next_match
        ]
        (foreign_text "history_search.zsh")
    );
  history_directories =
    file:
    let
      directory = dirOf file;
    in
    optional (file != null && directory != ".") { path = directory; };
  framework_directories =
    stated_framework:
    optional (stated_framework != null) { path = ".cache/oh-my-zsh"; };
in
adapter {
  port = ports.flavors.session.shell;
  dependencies.realizations.shell = type.realizations "shell" channels.shell;
  name = "zsh";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  settings = structure "zsh" {
    package = field type.derivation { default = packages.zsh; };
    aliases = field (type.map type.text) { default = { }; };
    framework = field (type.option framework) { default = null; };
    suggestions = field (type.option suggestions) { default = null; };
    highlighting = field (type.option highlighting) { default = null; };
    history = field history { default = { }; };
    options = field (type.list type.text) { default = [ ]; };
    variables = field (type.list session_variable) { default = [ ]; };
    initialization = field initialization { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package variables;
      offers = dependencies.realizations.shell;
      receptions = cymenixos.linux.offer_values offers;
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
      alias_entries = concatMap (role_aliases dependencies) alias_roles;
      alias_groups = groupBy entry_name alias_entries;
      offered_aliases = mapAttrs alias_value alias_groups;
      contested_groups = removeAttrs alias_groups (attrNames settings.aliases);
      aliases = offered_aliases // settings.aliases;
      alias_line = name: "alias -- ${name}=${quotation aliases.${name}}";
      alias_names = attrNames aliases;
      alias_lines = concatStringsSep "\n" (map alias_line alias_names);
      body = initialization_text "body" receptions;
      conclusion = initialization_text "conclusion" receptions;
      replacements = {
        "@zsh@" = "${package}";
        "@suggestions@" = optionalString (settings.suggestions != null) (
          suggestions_text settings.suggestions
        );
        "@completion@" = completion_text settings.framework;
        "@history_size@" = history_size_text node.history.size;
        "@history_file@" = history_file_text settings.history.file;
        "@highlighting_styles@" = highlighting_styles settings.highlighting theme;
        "@history_options@" = history_option_text node.history;
        "@options@" = concatStringsSep "\n" (map option_line settings.options);
        "@key_map@" = key_map_text node.line_editor.key_map;
        "@opening_initialization@" = settings.initialization.opening;
        "@initializations@" = body;
        "@body_initialization@" = settings.initialization.body;
        "@aliases@" = alias_lines;
        "@highlighting@" = highlighting_text settings.highlighting;
        "@history_search@" = history_search_text settings.history.search;
        "@closing_initializations@" = conclusion;
      };
      placeholders = attrNames replacements;
      values = attrValues replacements;
      run_command_text = replaceStrings placeholders values (foreign_text "zshrc");
      run_commands = writeText "zshrc" run_command_text;
      environment_text =
        replaceStrings
          [ "@framework_variables@" ]
          [
            (framework_variables settings.framework)
          ]
          (foreign_text "zshenv");
      environment_file = writeText "zshenv" environment_text;
      environment_path = "${configuration_directory}/environment";
      profile = writeText "zprofile" (
        ''
          if [ -r "$HOME/${environment_path}" ]; then
            . "$HOME/${environment_path}"
          fi
        ''
        + settings.initialization.login
      );
    in
    {
      interface = {
        inherit package;
        realization.home = [
          {
            programs = [ package ];
            session = {
              inherit variables environment_path;
            };
            files = [
              {
                path = ".zshenv";
                source = "${./foreign_code/home_zshenv}";
              }
              (configuration_file ".zshenv" "${environment_file}")
              (configuration_file ".zprofile" "${profile}")
              (configuration_file ".zshrc" "${run_commands}")
            ];
            directories =
              framework_directories settings.framework
              ++ history_directories settings.history.file;
          }
        ];
      };
      errors =
        theme_concern.errors
        ++ concatLists (mapAttrsToList alias_errors contested_groups)
        ++ concatMap language_errors offers;
    };
}
