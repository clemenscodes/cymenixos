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
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core.concern) binding;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  template = readFile ./foreign_code/kitty.conf;
  colors_template = readFile ./foreign_code/colors.conf;
  placeholders = [
    "@fonts@"
    "@theme@"
    "@socket@"
    "@shell@"
  ];
  remote_control = structure "kitty remote control" {
    socket = field type.text { default = "unix:/tmp/kitty"; };
  };
in
adapter {
  port = ports.flavors.applications.terminal;
  name = "kitty";
  receivers = [
    preferences
    shell
  ];
  settings = structure "kitty" {
    package = field type.derivation { default = packages.kitty; };
    remote_control = field remote_control { default = { }; };
    shell = field type.text { default = "."; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      font = binding {
        interface = dependencies.font;
        exception = node.appearance.fonts.monospace;
      };
      font_errors = core.concern.errors {
        interface = dependencies.font;
        exception = node.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
        key = ports.flavors.appearance.fonts.monospace.key;
      };
      theme = binding {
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
      font_lines = optionalString (font != null) ''
        font_family ${font.family}
        font_size ${toString font.size}

      '';
      theme_lines = optionalString (theme != null) (
        core.appearance.palette_text theme.palette colors_template
      );
      replacements = [
        font_lines
        theme_lines
        settings.remote_control.socket
        settings.shell
      ];
      configuration = writeText "kitty.conf" (
        replaceStrings placeholders replacements template
      );
    in
    {
      errors = font_errors ++ theme_errors;
      interface = {
        command = "kitty";
        desktop_entry = "kitty.desktop";
      };
      contributions = [
        (contribution shell {
          aliases.kssh = "kitten ssh";
          initialization.body.zsh = readFile ./foreign_code/initialization.zsh;
        })
        (contribution preferences {
          programs = [ settings.package ];
          files = [
            {
              path = ".config/kitty/kitty.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
