{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) optionalString;
  inherit (core.module_system.collection) default_interface;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core.concern) binding;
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
  dependencies.editors = type.option (type.collection editors);
  settings = structure "zathura" {
    package = structure.field type.derivation { default = packages.zathura; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      bound_theme = binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      bound_theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      theme_text = optionalString (bound_theme != null) (
        core.appearance.palette_text bound_theme.palette colors_template
      );
      editor = default_interface dependencies.editors "default_editor";
      editor_presence = editor != null;
      editor_text = optionalString editor_presence (synctex_line editor);
      configuration_text = theme_text + foreign_configuration + editor_text;
      configuration = writeText "zathurarc" configuration_text;
    in
    {
      errors = bound_theme_errors;
      interface = {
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
