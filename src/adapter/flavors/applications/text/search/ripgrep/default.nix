{
  core,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins) attrNames toString;
  inherit (packages) lib writeText;
  inherit (lib) concatLines optional optionals;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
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
    node: settings:
    let
      inherit (node) paths case lines;
      hidden_inclusion = paths.hidden_files == "inclusion";
      hidden_arguments = optional hidden_inclusion "--hidden";
      exclusion_arguments = map exclusion_argument paths.exclusions;
      style_arguments = map style_argument settings.line_numbers.styles;
    in
    width_arguments lines
    ++ hidden_arguments
    ++ exclusion_arguments
    ++ case_arguments.${case}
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
      ...
    }:
    let
      arguments = search_arguments node settings;
      configuration = writeText "ripgreprc" (concatLines arguments);
      home = account_home entries.user;
    in
    {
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
