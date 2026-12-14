{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    concatStringsSep
    isString
    readFile
    replaceStrings
    stringLength
    substring
    ;
  inherit (packages) lib writeText;
  inherit (lib) boolToString mapAttrs optional;
  inherit (structure) field option_field;
  listing = structure "swayimg listing" {
    adjacent_files = option_field type.boolean;
  };
  adjacency_line =
    adjacency: "swayimg.imagelist.adjacent = ${boolToString adjacency}\n";
  vim_keys = readFile ./foreign_code/vim_keys.lua;
  colors_template = readFile ./foreign_code/colors.lua;
  color_alpha =
    color: if stringLength color == 9 then substring 7 2 color else "ff";
  lua_color = color: "0x${color_alpha color}${substring 1 6 color}";
  lua_value = _: value: if isString value then lua_color value else value;
  colors_text =
    palette:
    cymenixos.appearance.palette_text (mapAttrs lua_value palette) colors_template;
  font_lines = font: ''
    swayimg.text.font = "${font.family}"
    swayimg.text.size = ${toString (font.size * 4 / 3)}
  '';
  binding_style =
    keyboard: if keyboard == null then null else keyboard.bindings.style;
  media_types = [
    "image/jpeg"
    "image/png"
    "image/gif"
    "image/webp"
    "image/bmp"
    "image/tiff"
    "image/avif"
    "image/heif"
    "image/heic"
    "image/svg+xml"
    "image/x-portable-pixmap"
    "image/x-portable-bitmap"
    "image/x-tga"
  ];
  media_type_text = concatStringsSep ";" media_types;
  template = readFile ./foreign_code/swayimg.desktop;
  entry_text = replaceStrings [ "@media_types@" ] [ media_type_text ] template;
  desktop_entry = writeText "swayimg.desktop" entry_text;
  command = "swayimg";
in
adapter {
  port = ports.flavors.applications.images.viewer;
  name = "swayimg";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  settings = structure "swayimg" {
    package = field type.derivation { default = packages.swayimg; };
    listing = field listing { default = { }; };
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
      inherit (settings.listing) adjacent_files;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      font_concern = cymenixos.concern {
        port = ports.flavors.appearance.fonts.text;
        interface = dependencies.fonts.text;
        exception = node.appearance.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      theme = theme_concern.value;
      font = font_concern.value;
      keyboard_concern = cymenixos.concern {
        port = ports.flavors.input.keyboard;
        interface = dependencies.keyboard;
        exception = node.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      style = binding_style keyboard_concern.value;
      initialization_parts =
        optional (theme != null) (colors_text theme.palette)
        ++ optional (font != null) (font_lines font)
        ++ optional (adjacent_files != null) (adjacency_line adjacent_files)
        ++ optional (style == "vim_style") vim_keys;
      initialization = writeText "init.lua" (
        concatStringsSep "" initialization_parts
      );
    in
    {
      errors = theme_concern.errors ++ font_concern.errors ++ keyboard_concern.errors;
      interface = {
        default_selection = node.default_viewer == entries.adapter;
        application = {
          inherit command media_types;
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "swayimg.desktop";
          };
          home = [
            {
              programs = [ settings.package ];
              files = [
                {
                  path = ".config/swayimg/init.lua";
                  source = "${initialization}";
                }
                {
                  path = ".local/share/applications/swayimg.desktop";
                  source = "${desktop_entry}";
                }
              ];
            }
          ];
        };
      };
    };
}
