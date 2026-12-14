{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    lib
    unixtools
    writeText
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optionalString
    unique
    ;
  inherit (structure) field;
  template =
    file: replacements:
    let
      placeholders = attrNames replacements;
      values = attrValues replacements;
      text = replaceStrings placeholders values (readFile file);
    in
    writeText (baseNameOf file) text;
  history_settings = structure "zsh history" {
    size = field (type.option type.integer) { default = null; };
    file = field (type.option type.text) { default = null; };
  };
  size_lines =
    size:
    optionalString (size != null) ''
      SAVEHIST=${toString size}
      HISTSIZE=${toString size}
    '';
  file_line = file: optionalString (file != null) "HISTFILE=${file}\n";
  history_text = history: size_lines history.size + file_line history.file;
  suse_prompt = "autoload -U promptinit && promptinit && prompt suse && setopt prompt_sp";
  argument_text = argument: escapeShellArg argument.text;
  rendering_text =
    rendering:
    let
      arguments = map argument_text rendering.arguments;
      command = concatStringsSep " " ([ rendering.program ] ++ arguments);
    in
    "setopt prompt_subst prompt_sp\nPROMPT=${escapeShellArg "$(${command})"}";
  terminal_variable_line = name: "export ${name}=$(tty)\n";
  prompt_text =
    prompt: if prompt == null then suse_prompt else rendering_text prompt.rendering;
in
adapter {
  port = ports.flavors.base.shells;
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.shells = type.realizations "shells" channels.shells;
  name = "zsh";
  realizations = [ "root" ];
  required_realizations = [ "root" ];
  settings = structure "zsh" {
    package = field type.derivation { default = packages.zsh; };
    history = field history_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) program_directories;
      receptions = cymenixos.linux.offer_values dependencies.realizations.shells;
      prompt_concern = cymenixos.concern {
        port = ports.flavors.session.shell.prompt;
        interface = dependencies.prompt;
        exception = if node.prompt then { } else null;
        path = [ "prompt" ];
      };
      inherit (settings) package;
      terminal_variables = unique (field_values [ "terminal_variables" ] receptions);
      program_path = concatStringsSep ":" program_directories;
      program_directory_line = optionalString (
        program_directories != [ ]
      ) "    export PATH=\"${program_path}:$PATH\"";
      run_commands = template ./foreign_code/zshrc {
        "@hostname@" = "${unixtools.hostname}/bin/hostname";
        "@coreutils@" = "${coreutils}";
        "@history@\n" = history_text settings.history;
        "@prompt@" = prompt_text prompt_concern.value;
        "@terminal_variables@" =
          concatMapStrings terminal_variable_line terminal_variables;
      };
      environment_file = template ./foreign_code/zshenv {
        "@zsh@" = "${package}";
        "@program_directories@" = program_directory_line;
      };
    in
    {
      inherit (prompt_concern) errors;
      interface.realization.root = [
        {
          programs = [ package ];
          configuration_files = [
            {
              path = "/etc/zshenv";
              source = "${environment_file}";
            }
            {
              path = "/etc/zprofile";
              source = "${./foreign_code/zprofile}";
            }
            {
              path = "/etc/zshrc";
              source = "${run_commands}";
            }
            {
              path = "/etc/zinputrc";
              source = "${./foreign_code/zinputrc}";
            }
          ];
        }
      ];
    };
}
