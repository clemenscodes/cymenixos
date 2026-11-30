{
  core,
  ports,
  packages,
}:
let
  inherit (builtins)
    length
    stringLength
    substring
    ;
  inherit (packages) lib;
  inherit (lib) concatMapStrings optional optionalString;
  inherit (core.module_system) contribution structure type;
  inherit (core) process storage;
  inherit (structure) field list_field;
  early_archive = import ../early_archive { inherit packages process storage; };
  appearance = import ../appearance { inherit packages process; };
  submenu = structure "submenu" {
    title = field type.text { };
    menu_path = field type.text { };
  };
  image_format = type.enumeration [
    "png"
    "jpeg"
  ];
  theme = structure "theme" {
    directory = field type.text { };
    fonts = list_field type.text;
    image_formats = field (type.list image_format) { default = [ "png" ]; };
  };
  appearance_settings = structure "grub appearance" {
    graphics_modes = list_field type.text;
    font = field (type.option type.text) { default = null; };
    background_image = field (type.option type.text) { default = null; };
    theme = field (type.option theme) { default = null; };
  };
  submenu_text = entry: ''
    submenu "${entry.title}" {
      configfile ${entry.menu_path}
    }
  '';
  entry_command = command: "  ${command}\n";
  initrd_line = line: "  ${line}\n";
  menu_path = "/boot/grub/grub.cfg";
  outcome =
    {
      node,
      settings,
      contributions,
    }:
    let
      inherit (node) files menu;
      mount_prefix = if files.mount_point == "/" then "" else files.mount_point;
      menu_location =
        path: substring (stringLength mount_prefix) (stringLength path) path;
      early_files = contribution.values [ "early_files" ] contributions;
      archive_part = early_archive {
        inherit early_files menu_location;
        boot_directory = files.directory;
      };
      look = appearance {
        inherit menu_location;
        settings = settings.appearance;
        boot_directory = files.directory;
      };
      default_line = optionalString (settings.submenus != [ ]) ''
        set default=${toString (length settings.submenus)}
      '';
      entry_commands = concatMapStrings entry_command settings.entry_commands;
      inherit (archive_part) menu_archive;
      initrd_lines =
        if early_files == [ ] then
          [ "initrd @initramfs@" ]
        else
          [
            "if [ -f ${menu_archive} ]; then"
            "  initrd @initramfs@ ${menu_archive}"
            "else"
            "  initrd @initramfs@"
            "fi"
          ];
      initrd_text = concatMapStrings initrd_line initrd_lines;
      transition_steps = look.steps ++ archive_part.steps;
      transition_presence = transition_steps != [ ];
      hierarchy_contribution = contribution ports.flavors.base.hierarchy {
        steps.transition = transition_steps;
      };
    in
    {
      menu_search_path = menu_location menu_path;
      interface = {
        menu = {
          path = menu_path;
          header =
            "set timeout=${toString menu.timeout}\n"
            + default_line
            + look.text
            + concatMapStrings submenu_text settings.submenus;
          entry_template = ''
            menuentry "@title@" {
              set gfxpayload=keep
            ${entry_commands}  linux @kernel@ @parameters@
            ${initrd_text}}
          '';
        };
        inherit files;
      };
      contributions = optional transition_presence hierarchy_contribution;
    };
in
{
  settings_fields = {
    submenus = list_field submenu;
    appearance = field appearance_settings { default = { }; };
    entry_commands = list_field type.text;
  };
  inherit outcome;
}
