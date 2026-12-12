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
  inherit (packages) makeWrapper symlinkJoin writeText;
  inherit (ports) preferences;
  inherit (structure) field;
  dark_preferences = {
    dark_mode = "yes";
    light_mode = "no";
  };
  configuration_text = mode: ''
    (prefer-dark-theme ${dark_preferences.${mode}})
  '';
  themed_package =
    package: mode:
    let
      configuration = writeText "gimprc" (configuration_text mode);
    in
    symlinkJoin {
      inherit (package) name;
      paths = [ package ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        for program in "$out"/bin/gimp "$out"/bin/gimp-[0-9]*; do
          wrapProgram "$program" --add-flags "--system-gimprc=${configuration}"
        done
      '';
    };
in
adapter {
  port = ports.flavors.applications.images.editor;
  name = "gimp";
  receivers = [ preferences ];
  settings = structure "gimp" {
    package = field type.derivation { default = packages.gimp; };
  };
  implementation =
    {
      settings,
      node,
      entries,
      dependencies,
      ...
    }:
    let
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
      package =
        if theme == null then
          settings.package
        else
          themed_package settings.package theme.mode;
    in
    {
      inherit (theme_concern) errors;
      interface.default = node.default_editor == entries.adapter;
      interface.application = {
        command = "gimp";
        desktop_entry = "gimp.desktop";
        media_types = [ ];
      };
      contributions = [
        (contribution preferences { programs = [ package ]; })
      ];
    };
}
