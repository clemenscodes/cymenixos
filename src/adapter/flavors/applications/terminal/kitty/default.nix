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
  inherit (builtins)
    concatStringsSep
    elemAt
    genList
    length
    readFile
    replaceStrings
    ;
  inherit (packages) lib writeText;
  inherit (lib) optionalString take;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  template = readFile ./foreign_code/kitty.conf;
  colors_template = readFile ./foreign_code/colors.conf;
  mark_template = readFile ./foreign_code/mark.conf;
  mark_capacity = 3;
  mark_lines =
    marks:
    let
      kitty_marks = take mark_capacity marks;
      mark_line =
        index:
        replaceStrings
          [ "@index@" "@mark@" ]
          [
            (toString (index + 1))
            (elemAt kitty_marks index)
          ]
          mark_template;
    in
    concatStringsSep "" (genList mark_line (length kitty_marks));
  colors_text =
    palette:
    let
      template =
        replaceStrings [ "@marks@" ] [ (mark_lines palette.terminal.marks) ]
          colors_template;
    in
    cymenixos.appearance.palette_text palette template;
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
      entries,
      ...
    }:
    let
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
      font_lines = optionalString (font != null) ''
        font_family ${font.family}
        font_size ${toString font.size}

      '';
      theme_lines = optionalString (theme != null) (colors_text theme.palette);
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
      errors = font_concern.errors ++ theme_concern.errors;
      interface.default = node.default_terminal == entries.adapter;
      interface.application = {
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
