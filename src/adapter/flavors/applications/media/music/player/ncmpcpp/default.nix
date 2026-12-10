{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    any
    concatStringsSep
    filter
    readFile
    replaceStrings
    ;
  inherit (packages) lib mpc writeText;
  inherit (lib)
    flip
    hasInfix
    optional
    optionals
    splitString
    ;
  inherit (cymenixos.selection) default_interface;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.text) editors;
  inherit (structure) field;
  visualized_player = packages.ncmpcpp.override {
    visualizerSupport = true;
    clockSupport = true;
  };
  template = readFile ./foreign_code/config;
  visualizer_template = readFile ./foreign_code/visualizer;
  visualizer_placeholders = [ "@visualizer_data_source@" ];
  library_placeholders = [ "@music_directory@" ];
  editor_placeholders = [
    "@external_editor@"
    "@console_editor@"
  ];
  editor_line = line: any (flip hasInfix line) editor_placeholders;
  editor_absence = line: !(editor_line line);
  editor_free_text =
    text:
    let
      lines = splitString "\n" text;
    in
    concatStringsSep "\n" (filter editor_absence lines);
  console_values = {
    terminal = "yes";
    window = "no";
  };
  editor_values = editor: [
    editor.application.command
    console_values.${editor.surface}
  ];
  editor_text =
    editor: text:
    if editor == null then
      editor_free_text text
    else
      replaceStrings editor_placeholders (editor_values editor) text;
  visualizer_text =
    visualizer:
    let
      data_source = replaceStrings [ "$HOME/" ] [ "~/" ] visualizer.pipe;
    in
    replaceStrings visualizer_placeholders [ data_source ] visualizer_template;
  library_text =
    library: replaceStrings library_placeholders [ library.directory ] template;
  server_absence = error.mismatch.type {
    path = [ "servers" ];
    expectation = "one server of music or a default server";
    finding = "none";
  };
  configuration_text =
    server: editors:
    let
      editor = default_interface editors;
      base_text = editor_text editor (library_text server.library);
      inherit (server) visualizer;
      visualizer_lines =
        if visualizer == null then "" else visualizer_text visualizer;
    in
    base_text + visualizer_lines;
in
adapter {
  port = ports.flavors.applications.media.music.player;
  name = "ncmpcpp";
  receivers = [ preferences ];
  dependencies = {
    editors = type.map (type.adapter editors);
  };
  settings = structure "ncmpcpp" {
    package = field type.derivation { default = visualized_player; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      server = default_interface dependencies.servers;
      server_presence = server != null;
      configuration = writeText "config" (
        configuration_text server dependencies.editors
      );
    in
    {
      errors = optional (!server_presence) server_absence;
      contributions = optionals server_presence [
        (contribution preferences {
          programs = [
            settings.package
            mpc
          ];
          files = [
            {
              path = ".config/ncmpcpp/config";
              source = "${configuration}";
            }
            {
              path = ".config/ncmpcpp/bindings";
              source = "${./foreign_code/bindings}";
            }
          ];
        })
      ];
    };
}
