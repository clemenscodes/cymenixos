{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elem
    elemAt
    filter
    head
    match
    ;
  own_settings = [
    "bios_boot"
    "efi_system"
    "firmware"
  ];
  bootloaders = cymenixos.tree.nodes."system/startup/bootloader".adapters;
  inherit (bootloaders) grub_efi grub_bios;
  system_place = {
    pool = "system";
    partition = "efi";
  };
  settings_for =
    value:
    cymenixos.filling {
      type = grub_efi.settings;
      inherit value;
    };
  settings = settings_for { efi_system = system_place; };
  system_file_system = {
    mount_point = "/efi";
    root = "";
    mount_plan = "start";
    firmware_drivers = [ ];
    entries = system_place;
  };
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_theme =
    (catppuccin.implementation {
      node.shape.corner_radius = null;
      settings = cymenixos.filling {
        type = catppuccin.settings;
        value = { };
      };
    }).interface;
  monospace_font = {
    family = "Iosevka";
    size = 16;
    package = "/iosevka";
    file = "/iosevka/share/fonts/truetype/Iosevka-Regular.ttf";
    features = {
      ligatures = "presence";
      icons = "absence";
    };
  };
  flavor_dependencies = {
    flavors.settings.default_flavor = "desktop";
    themes = { };
    fonts.monospace = { };
  };
  themed_dependencies = {
    flavors.settings.default_flavor = "desktop";
    themes.desktop = catppuccin_theme;
    fonts.monospace.desktop = monospace_font;
  };
  look_for =
    appearance:
    let
      result =
        (themed_outcome_for (settings_for {
          efi_system = system_place;
          inherit appearance;
        }))
          "efi_application";
      inherit (result.interface.menu) header;
      boot_steps = (head result.contributions).value.steps.boot;
      step_names = map (step: step.name) boot_steps;
      font_presence = step: step.name == "appearance_font";
      font_steps = filter font_presence boot_steps;
      font_source = step: (elemAt step.invocation.arguments 2).text;
      font_sources = map font_source font_steps;
      port_font_presence = source: match ".*-grub-font.pf2" source != null;
      appearance_presence = name: match "appearance_.*" name != null;
    in
    {
      theme =
        match ".*set theme=/boot/cymenixos/grub/theme/theme.txt.*" header != null;
      font = match ".*loadfont /boot/cymenixos/grub/font.pf2.*" header != null;
      font_sources = map port_font_presence font_sources;
      appearance_steps = filter appearance_presence step_names;
    };
  outcome_for =
    stated_settings: file_systems: start:
    grub_efi.implementation {
      node = {
        files = {
          directory = "/boot/cymenixos";
          mount_point = "/";
        };
        menu.timeout = 0;
      };
      settings = stated_settings;
      contributions = [ { inherit file_systems; } ];
      dependencies = flavor_dependencies // {
        firmware = { inherit start; };
      };
    };
  themed_outcome_for =
    stated_settings: start:
    grub_efi.implementation {
      node = {
        files = {
          directory = "/boot/cymenixos";
          mount_point = "/";
        };
        menu.timeout = 0;
      };
      settings = stated_settings;
      contributions = [ { file_systems = [ system_file_system ]; } ];
      dependencies = themed_dependencies // {
        firmware.start = start;
      };
    };
  outcome = outcome_for settings [ system_file_system ];
  inherit ((outcome "efi_application").interface) installation;
in
[
  {
    name =
      "the theme and the monospace font of the default flavor give the menu its theme and its"
      + " font";
    outcome = look_for { };
    expectation = {
      theme = true;
      font = true;
      font_sources = [ true ];
      appearance_steps = [
        "appearance_directory"
        "appearance_font"
        "appearance_theme"
      ];
    };
  }
  {
    name = "the absence of the theme and the font in the appearance keeps the menu of GRUB";
    outcome = look_for {
      theme.presence = "absence";
      fonts.monospace.presence = "absence";
    };
    expectation = {
      theme = false;
      font = false;
      font_sources = [ ];
      appearance_steps = [ ];
    };
  }
  {
    name = "stated colours and a stated font win over the theme and the font of the flavor";
    outcome = look_for {
      colors.normal = "white/black";
      font = "/grub/unicode.pf2";
    };
    expectation = {
      theme = false;
      font = true;
      font_sources = [ false ];
      appearance_steps = [
        "appearance_directory"
        "appearance_font"
      ];
    };
  }
  {
    name = "grub_efi depends on the platform of the firmware";
    outcome = grub_efi.dependencies.firmware.port.key;
    expectation = "system.hardware.firmware.platform";
  }
  {
    name =
      "grub_efi shares the settings of the menu with grub_bios and adds the drivers of the "
      + "firmware the owner confirmed";
    outcome = {
      shared = filter (name: !(elem name own_settings)) (
        attrNames grub_efi.settings.fields
      );
      own = filter (name: elem name own_settings) (
        attrNames grub_efi.settings.fields
      );
    };
    expectation = {
      shared = filter (name: name != "bios_boot") (
        attrNames grub_bios.settings.fields
      );
      own = own_settings;
    };
  }
  {
    name = "grub_efi confirms no driver of the firmware unless the owner names it";
    outcome = settings.firmware.confirmed_drivers;
    expectation = [ ];
  }
  {
    name =
      "grub_efi fills the EFI system partition it names, mounted where its file system states,"
      + " and no BIOS boot partition unless it names one";
    outcome = {
      tree = match ".*-grub-efi-system-tree" installation.efi_system.tree;
      inherit (installation.efi_system) pool partition mount_point;
      inherit (installation) disk boot_tree;
    };
    expectation = {
      tree = [ ];
      pool = "system";
      partition = "efi";
      mount_point = "/efi";
      disk = null;
      boot_tree = null;
    };
  }
  {
    name = "grub_efi fills the BIOS boot partition of a hybrid disk where it names one";
    outcome =
      let
        hybrid_settings = settings_for {
          efi_system = system_place;
          bios_boot = {
            pool = "system";
            partition = "bios_boot";
          };
        };
        hybrid_installation =
          (outcome_for hybrid_settings [ system_file_system ] "efi_application")
          .interface.installation;
      in
      {
        tool = baseNameOf hybrid_installation.disk.tool;
        inherit (hybrid_installation.disk) partition;
      };
    expectation = {
      tool = "grub-bios-installation";
      partition = "bios_boot";
    };
  }
  {
    name = "an EFI system partition without a mounted file system is an error at efi_system";
    outcome =
      map (error: error.path)
        (outcome_for settings [ ] "efi_application").errors;
    expectation = [ [ "efi_system" ] ];
  }
  {
    name = "grub_efi reads the menu of the root as every GRUB does";
    outcome = (outcome "efi_application").interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name = "a firmware that starts the boot sector is an error";
    outcome = map cymenixos.error.description (outcome "boot_sector").errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the efi_application, "
        + "found a firmware that starts the boot_sector"
      )
    ];
  }
]
