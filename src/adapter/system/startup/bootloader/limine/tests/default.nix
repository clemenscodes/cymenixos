{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    match
    substring
    ;
  inherit (cymenixos) filling;
  inherit (cymenixos.tree.nodes."system/startup/bootloader".adapters) limine;
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_theme =
    (catppuccin.implementation {
      node.shape.corner_radius = null;
      settings = filling {
        type = catppuccin.settings;
        value = { };
      };
    }).interface;
  boot_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  flavor_dependencies = themes: {
    realizations.boot = [ ];
    flavors.settings.default_flavor = "desktop";
    inherit themes;
    fonts.monospace = { };
  };
  arguments = start: mount_point: {
    node = {
      files.retention = null;
      menu.timeout = 0;
    };
    settings = {
      files = {
        directory = "${mount_point}/cymenixos";
        inherit mount_point;
      };
      efi_system = {
        pool = "system";
        partition = "boot";
      };
      bios_boot = {
        pool = "system";
        partition = "bios_boot";
      };
      appearance = filling {
        type = cymenixos.appearance.structures.exception;
        value = { };
      };
    };
    dependencies = flavor_dependencies { } // {
      firmware = { inherit start; };
      realizations.boot = map boot_offer (boot_values mount_point);
    };
  };
  boot_values = mount_point: [
    {
      file_systems = [
        {
          inherit mount_point;
          root = "";
          mount_stage = "start";
          firmware_drivers = [ ];
          entries = {
            pool = "system";
            partition = "boot";
          };
        }
      ];
    }
  ];
  bootloader_view =
    result:
    result
    // {
      interface = builtins.head result.interface.realization.bootloader;
    };
  outcome =
    start: mount_point:
    bootloader_view (limine.implementation (arguments start mount_point));
  efi_arguments = arguments "efi_application" "/boot";
  efi_outcome = outcome "efi_application" "/boot";
  measured_outcome = limine.implementation {
    inherit (efi_arguments) node settings;
    dependencies = efi_arguments.dependencies // {
      realizations.boot = map boot_offer (
        boot_values "/boot"
        ++ [ { measured_programs = [ { sealing = "/sealing"; } ]; } ]
      );
    };
  };
  inherit (efi_outcome.interface) installation menu;
  theme_header =
    theme: exception:
    (bootloader_view (
      limine.implementation (
        efi_arguments
        // {
          settings = efi_arguments.settings // {
            appearance = filling {
              type = cymenixos.appearance.structures.exception;
              value = exception;
            };
          };
          dependencies = efi_arguments.dependencies // {
            themes.desktop = theme;
          };
        }
      )
    )).interface.menu.header;
  themed_header = theme_header catppuccin_theme;
  translucent_theme = catppuccin_theme // {
    palette = catppuccin_theme.palette // {
      background = "#11223380";
    };
  };
  inherit (catppuccin_theme) palette;
  bare_color = color: substring 1 6 color;
  terminal_colors =
    colors:
    concatStringsSep ";" (
      map (name: bare_color colors.${name}) [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "white"
      ]
    );
in
[
  {
    name = "limine starts from a BIOS and from UEFI";
    outcome = map (start: (outcome start "/boot").errors or [ ]) [
      "boot_sector"
      "efi_application"
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name =
      "a program that seals to the measurements of the start is an error, since limine predicts"
      + " none and nothing would be sealed";
    outcome = map (stated_error: stated_error.path) measured_outcome.errors;
    expectation = [ [ "measured_programs" ] ];
  }
  {
    name = "a firmware that reads a menu of GRUB is an error";
    outcome = map cymenixos.error.description (outcome "menu_file" "/boot").errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the boot_sector or an efi_application, "
        + "found a firmware that starts the menu_file"
      )
    ];
  }
  {
    name = "limine reads FAT alone and retains its menu below the mount point of the boot files";
    outcome = {
      inherit (efi_outcome.interface) formats;
      inherit (menu) path header;
    };
    expectation = {
      formats = [ "vfat" ];
      path = "/boot/limine/limine.conf";
      header = "timeout: 0\n";
    };
  }
  {
    name = "the palette of the theme of the default flavor colours the terminal of limine";
    outcome = themed_header { };
    expectation =
      "timeout: 0\n"
      + "term_background: ${bare_color palette.background}\n"
      + "term_foreground: ${bare_color palette.foreground}\n"
      + "term_palette: ${terminal_colors palette.terminal.regular_colors}\n"
      + "term_palette_bright: ${terminal_colors palette.terminal.bright_colors}\n";
  }
  {
    name = "limine reads the colour of the theme without its transparency";
    outcome = match ".*term_background: ([^\n]*)\n.*" (
      theme_header translucent_theme { }
    );
    expectation = [ "112233" ];
  }
  {
    name = "the absence of the theme in the appearance of limine retains its own colours";
    outcome = themed_header { theme = null; };
    expectation = "timeout: 0\n";
  }
  {
    name = "an entry of limine starts Linux from the partition of its menu";
    outcome = menu.entry_template;
    expectation = ''
      /@title@
          protocol: linux
          path: boot():@kernel@
          cmdline: @parameters@
          module_path: boot():@initramfs@
    '';
  }
  {
    name =
      "limine fills the BIOS boot partition and the EFI system partition it names and the boot"
      + " files";
    outcome = {
      disk = baseNameOf installation.disk.tool;
      disk_partition = installation.disk.partition;
      efi_system = match ".*-limine-trees/efi_system" installation.efi_system.tree;
      inherit (installation.efi_system) mount_point;
      boot_tree = match ".*-limine-trees/boot" installation.boot_tree;
      inherit (installation) optical_disc;
    };
    expectation = {
      disk = "limine-bios-installation";
      disk_partition = "bios_boot";
      efi_system = [ ];
      mount_point = "/boot";
      boot_tree = [ ];
      optical_disc = null;
    };
  }
]
