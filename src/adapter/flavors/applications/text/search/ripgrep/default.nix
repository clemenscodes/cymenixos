{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    readFile
    substring
    toString
    ;
  inherit (packages) lib writeShellApplication writeText;
  inherit (lib) concatLines optional optionals;
  inherit (structure) field;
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
  lines_structure = structure "ripgrep lines" {
    width = field (type.option type.integer) { default = 150; };
    preview = field type.boolean { default = true; };
  };
  stated_value = value: fallback: if value == null then fallback else value;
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
      preview_presence = lines.preview;
      preview_arguments = optional preview_presence "--max-columns-preview";
    in
    optionals width_presence ([ width_argument ] ++ preview_arguments);
  search_arguments =
    node: settings: theme:
    let
      inherit (node) paths case;
      lines = {
        width = stated_value node.lines.width settings.lines.width;
        preview = stated_value node.lines.preview settings.lines.preview;
      };
      exclusions = settings.exclusions ++ paths.exclusions;
      hidden_inclusion = paths.hidden_files;
      hidden_arguments = optional hidden_inclusion "--hidden";
      exclusion_arguments = map exclusion_argument exclusions;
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
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "ripgrep" {
    package = field type.derivation { default = packages.ripgrep; };
    line_numbers = field line_numbers { default = { }; };
    lines = field lines_structure { default = { }; };
    exclusions = field (type.list type.text) { default = [ ".git/*" ]; };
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
      line_listing = writeShellApplication {
        name = "rg-lines";
        runtimeInputs = [ settings.package ];
        text = readFile ./line_listing.sh;
      };
    in
    {
      inherit (theme_concern) errors;
      interface = {
        program = "${settings.package}/bin/rg";
        line_listing = "${line_listing}/bin/rg-lines";
      };
      interface.realization = {
        home = [
          {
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
          }
        ];
      };
    };
}
