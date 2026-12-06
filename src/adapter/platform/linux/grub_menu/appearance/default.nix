{
  packages,
  process,
}:
{
  settings,
  boot_directory,
  menu_location,
}:
let
  inherit (builtins) concatStringsSep head match;
  inherit (packages) coreutils lib;
  inherit (lib)
    concatMapStrings
    optional
    optionalString
    optionals
    ;
  inherit (settings) font background_image theme;
  directory = "${boot_directory}/grub";
  font_path = "${directory}/font.pf2";
  background_extension = head (match ".*[.]([^.]*)" background_image);
  background_module =
    if background_extension == "jpg" then "jpeg" else background_extension;
  background_path = "${directory}/background.${background_extension}";
  theme_path = "${directory}/theme";
  graphics_modes = concatStringsSep "," settings.graphics_modes;
  font_text = optionalString (font != null) ''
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
    if background_image --mode 'stretch' ${menu_location background_path}; then
      set color_normal=white/black
      set color_highlight=black/white
    else
      set menu_color_normal=cyan/blue
      set menu_color_highlight=white/blue
    fi
  '';
  theme_location = menu_location theme_path;
  theme_text =
    let
      module_line = image_format: "insmod ${image_format}\n";
      font_line = font_name: "loadfont ${theme_location}/${font_name}\n";
    in
    optionalString (theme != null) (
      concatMapStrings module_line theme.image_formats
      + "set theme=${theme_location}/theme.txt\nexport theme\n"
      + concatMapStrings font_line theme.fonts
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
    theme.directory
    theme_path
  ];
  font_presence = font != null;
  background_presence = background_image != null;
  theme_presence = theme != null;
  appearance_presence = font_presence || background_presence || theme_presence;
  font_step = copy_step "appearance_font" [
    font
    font_path
  ];
  background_step = copy_step "appearance_background" [
    background_image
    background_path
  ];
  theme_step = copy_step "appearance_theme" theme_arguments;
in
{
  text = font_text + background_text + theme_text;
  steps = optionals appearance_presence (
    [ directory_step ]
    ++ optional font_presence font_step
    ++ optional background_presence background_step
    ++ optional theme_presence theme_step
  );
}
