{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib)
    concatStrings
    concatStringsSep
    escapeShellArg
    mapAttrsToList
    optionalString
    ;
  inherit (cymenixos.selection) default_interface;
  inherit (ports) preferences;
  inherit (structure) field option_field;
  colors_template = readFile ./foreign_code/colors.zathurarc;
  page_padding = structure "zathura page padding" {
    horizontal = field type.integer { default = 1; };
    vertical = field type.integer { default = 1; };
  };
  status_bar_padding = structure "zathura status bar padding" {
    horizontal = field type.integer { default = 8; };
    vertical = field type.integer { default = 2; };
  };
  padding = structure "zathura padding" {
    page = field page_padding { default = { }; };
    status_bar = field status_bar_padding { default = { }; };
  };
  presences = type.enumeration [
    "presence"
    "absence"
  ];
  synctex = structure "zathura synctex" {
    command = option_field type.text;
    editor = field presences { default = "presence"; };
  };
  quoted_text =
    text: "\"${replaceStrings [ "\\" "\"" ] [ "\\\\" "\\\"" ] text}\"";
  option_line = name: value: "set ${name}\t${quoted_text value}\n";
  binding_line = key: command: "map ${key}\t${command}\n";
  position_argument =
    argument:
    escapeShellArg (
      replaceStrings [ "@file@" "@line@" ] [ "%{input}" "%{line}" ] argument.text
    );
  position_command =
    position:
    let
      inherit (position.invocation) program arguments;
      argument_texts = map position_argument arguments;
    in
    concatStringsSep " " ([ (escapeShellArg program) ] ++ argument_texts);
in
adapter {
  port = ports.flavors.applications.documents.viewer;
  name = "zathura";
  receivers = [ preferences ];
  settings = structure "zathura" {
    package = field type.derivation { default = packages.zathura; };
    padding = field padding { default = { }; };
    synctex = field synctex { default = { }; };
    bindings = field (type.map type.text) { default = { }; };
    sandbox = field (type.option (
      type.enumeration [
        "none"
        "normal"
        "strict"
      ]
    )) { default = null; };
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
      bound_theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      bound_theme = bound_theme_concern.value;
      theme_text = optionalString (bound_theme != null) (
        cymenixos.appearance.palette_text bound_theme.palette colors_template
      );
      font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      font = font_concern.value;
      font_text = optionalString (font != null) (
        option_line "font" "${font.family} ${toString font.size}"
      );
      editor = default_interface dependencies.editors;
      position =
        if settings.synctex.editor == "presence" then editor.position or null else null;
      position_text = optionalString (position != null) (
        option_line "synctex-editor-command" (position_command position)
      );
      option_text = concatStrings [
        font_text
        (option_line "page-h-padding" (toString settings.padding.page.horizontal))
        (option_line "page-v-padding" (toString settings.padding.page.vertical))
        (option_line "selection-clipboard" node.selection.target)
        (option_line "statusbar-h-padding" (
          toString settings.padding.status_bar.horizontal
        ))
        (option_line "statusbar-v-padding" (
          toString settings.padding.status_bar.vertical
        ))
        (option_line "synctex" "true")
        (optionalString (settings.sandbox != null) (
          option_line "sandbox" settings.sandbox
        ))
      ];
      synctex_text =
        if settings.synctex.command == null then
          position_text
        else
          option_line "synctex-editor-command" settings.synctex.command;
      binding_text = concatStrings (mapAttrsToList binding_line settings.bindings);
      configuration_text = theme_text + option_text + synctex_text + binding_text;
      configuration = writeText "zathurarc" configuration_text;
    in
    {
      errors = bound_theme_concern.errors ++ font_concern.errors;
      interface.default = node.default_viewer == entries.adapter;
      interface.application = {
        command = "zathura";
        desktop_entry = "org.pwmt.zathura-pdf-mupdf.desktop";
        media_types = [ "application/pdf" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files = [
            {
              path = ".config/zathura/zathurarc";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
