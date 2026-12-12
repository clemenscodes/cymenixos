{
  packages,
  process,
  palette_text,
}:
{
  settings,
  theme,
  font,
  boot_directory,
  menu_location,
}:
let
  inherit (builtins)
    all
    concatStringsSep
    head
    match
    readFile
    ;
  inherit (packages) callPackage coreutils lib;
  inherit (lib)
    concatMapStrings
    optional
    optionalString
    optionals
    ;
  inherit (settings)
    background_image
    menu_theme
    colors
    ;
  directory = "${boot_directory}/grub";
  font_path = "${directory}/font.pf2";
  background_extension = head (match ".*[.]([^.]*)" background_image);
  background_module =
    if background_extension == "jpg" then "jpeg" else background_extension;
  background_path = "${directory}/background.${background_extension}";
  theme_path = "${directory}/theme";
  graphics_modes = concatStringsSep "," settings.graphics_modes;
  port_font = callPackage ./font { inherit (font) file size; };
  menu_font =
    if settings.font != null then
      settings.font
    else if font != null then
      port_font
    else
      null;
  font_text = optionalString (menu_font != null) ''
    if [ "''${grub_platform}" = "efi" ]; then
      insmod efi_gop
      insmod efi_uga
    elif [ "''${grub_platform}" = "pc" ]; then
      insmod vbe
    fi
    if [ "''${grub_platform}" != "coreboot" ]; then
      insmod font
      insmod gfxterm
    fi
    if loadfont ${menu_location font_path}; then
      set gfxmode=${graphics_modes}
      set gfxpayload=keep
      if [ "''${serial_terminal}" = "present" ]; then
        terminal_output gfxterm serial
      else
        terminal_output gfxterm
      fi
    fi
  '';
  background_text = optionalString (background_image != null) ''
    insmod ${background_module}
    background_image --mode 'stretch' ${menu_location background_path}
  '';
  color_line =
    name: color: optionalString (color != null) "set ${name}=${color}\n";
  stated_colors = [
    colors.normal
    colors.highlight
    colors.menu.normal
    colors.menu.highlight
  ];
  color_absence = all (color: color == null) stated_colors;
  color_text =
    color_line "color_normal" colors.normal
    + color_line "color_highlight" colors.highlight
    + color_line "menu_color_normal" colors.menu.normal
    + color_line "menu_color_highlight" colors.menu.highlight;
  palette_presence = theme != null && menu_theme == null && color_absence;
  palette_theme_text = palette_text theme.palette (
    readFile ./foreign_code/theme.txt
  );
  palette_theme = {
    directory = "${packages.writeTextDir "theme.txt" palette_theme_text}";
    fonts = [ ];
    image_formats = [ ];
  };
  menu_look =
    if menu_theme != null then
      menu_theme
    else if palette_presence then
      palette_theme
    else
      null;
  theme_location = menu_location theme_path;
  theme_text =
    let
      module_line = image_format: "insmod ${image_format}\n";
      font_line = font_name: "loadfont ${theme_location}/${font_name}\n";
    in
    optionalString (menu_look != null) (
      concatMapStrings module_line menu_look.image_formats
      + "set theme=${theme_location}/theme.txt\nexport theme\n"
      + concatMapStrings font_line menu_look.fonts
    );
  copy = "${coreutils}/bin/cp";
  copy_options = [
    "--dereference"
    "--force"
  ];
  copy_step =
    name: arguments:
    process.program_step name copy (copy_options ++ arguments) [
      "appearance_directory"
    ];
  directory_step =
    process.program_step "appearance_directory" "${coreutils}/bin/install"
      [
        "--directory"
        directory
      ]
      [ "activation" ];
  theme_arguments = [
    "--recursive"
    "--no-target-directory"
    menu_look.directory
    theme_path
  ];
  font_presence = menu_font != null;
  background_presence = background_image != null;
  theme_presence = menu_look != null;
  appearance_presence = font_presence || background_presence || theme_presence;
  font_step = copy_step "appearance_font" [
    "${menu_font}"
    font_path
  ];
  background_step = copy_step "appearance_background" [
    background_image
    background_path
  ];
  theme_step = copy_step "appearance_theme" theme_arguments;
in
{
  text = font_text + background_text + color_text + theme_text;
  steps = optionals appearance_presence (
    [ directory_step ]
    ++ optional font_presence font_step
    ++ optional background_presence background_step
    ++ optional theme_presence theme_step
  );
}
