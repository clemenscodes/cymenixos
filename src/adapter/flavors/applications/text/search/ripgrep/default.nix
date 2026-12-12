{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) attrNames substring toString;
  inherit (packages) lib writeText;
  inherit (lib) concatLines optional optionals;
  inherit (structure) field;
  inherit (ports) preferences;
  configuration_path = ".config/ripgrep/ripgreprc";
  case_arguments = {
    distinction = [ ];
    indifference = [ "--ignore-case" ];
    capital_distinction = [ "--smart-case" ];
  };
  style_names = {
    boldface = "bold";
    intensity = "intense";
    underline = "underline";
  };
  styles = type.enumeration (attrNames style_names);
  line_numbers = structure "ripgrep line numbers" {
    styles = field (type.list styles) { default = [ "boldface" ]; };
  };
  exclusion_argument = pattern: "--glob=!${pattern}";
  channel = color: start: "0x${substring start 2 color}";
  channels = color: "${channel color 1},${channel color 3},${channel color 5}";
  color_argument = kind: color: "--colors=${kind}:fg:${channels color}";
  palette_arguments = palette: [
    (color_argument "path" palette.accent)
    (color_argument "line" palette.subtext)
    (color_argument "match" palette.highlight)
  ];
  style_argument = style: "--colors=line:style:${style_names.${style}}";
  width_arguments =
    lines:
    let
      width_presence = lines.width != null;
      width_argument = "--max-columns=${toString lines.width}";
      preview_presence = lines.overflow == "preview";
      preview_arguments = optional preview_presence "--max-columns-preview";
    in
    optionals width_presence ([ width_argument ] ++ preview_arguments);
  search_arguments =
    node: settings: theme:
    let
      inherit (node) paths case lines;
      hidden_inclusion = paths.hidden_files == "inclusion";
      hidden_arguments = optional hidden_inclusion "--hidden";
      exclusion_arguments = map exclusion_argument paths.exclusions;
      style_arguments = map style_argument settings.line_numbers.styles;
      theme_arguments = optionals (theme != null) (palette_arguments theme.palette);
    in
    width_arguments lines
    ++ hidden_arguments
    ++ exclusion_arguments
    ++ case_arguments.${case}
    ++ theme_arguments
    ++ style_arguments;
in
adapter {
  port = ports.flavors.applications.text.search;
  name = "ripgrep";
  receivers = [ preferences ];
  settings = structure "ripgrep" {
    package = field type.derivation { default = packages.ripgrep; };
    line_numbers = field line_numbers { default = { }; };
  };
  implementation =
    {
      node,
      settings,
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
      arguments = search_arguments node settings theme_concern.value;
      configuration = writeText "ripgreprc" (concatLines arguments);
      home = account_home entries.user;
    in
    {
      inherit (theme_concern) errors;
      contributions = [
        (contribution preferences {
          programs = [ settings.package ];
          files = [
            {
              path = configuration_path;
              source = "${configuration}";
            }
          ];
          session.variables = [
            {
              name = "RIPGREP_CONFIG_PATH";
              value = "${home}/${configuration_path}";
            }
          ];
        })
      ];
    };
}
