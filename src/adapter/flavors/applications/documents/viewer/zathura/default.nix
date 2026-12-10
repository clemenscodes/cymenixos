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
  inherit (lib) optionalString;
  inherit (cymenixos.selection) default_interface;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.text) editors;
  foreign_configuration = readFile ./foreign_code/zathurarc;
  synctex_template = readFile ./foreign_code/synctex_editor;
  colors_template = readFile ./foreign_code/colors.zathurarc;
  synctex_line =
    editor:
    let
      inherit (editor.application) command;
    in
    replaceStrings [ "@editor@" ] [ command ] synctex_template;
in
adapter {
  port = ports.flavors.applications.documents.viewer;
  name = "zathura";
  receivers = [ preferences ];
  dependencies.editors = type.map (type.adapter editors);
  settings = structure "zathura" {
    package = structure.field type.derivation { default = packages.zathura; };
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
      editor = default_interface dependencies.editors;
      editor_presence = editor != null;
      editor_text = optionalString editor_presence (synctex_line editor);
      configuration_text = theme_text + foreign_configuration + editor_text;
      configuration = writeText "zathurarc" configuration_text;
    in
    {
      inherit (bound_theme_concern) errors;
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
