{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elem
    elemAt
    filter
    length
    match
    ;
  own_settings = [
    "bios_boot"
    "efi_system"
    "firmware"
  ];
  bootloaders = cymenixos.tree.nodes."system/startup/bootloader".adapters;
  inherit (bootloaders) grub_efi grub_bios;
  system_location = {
    pool = "system";
    partition = "efi";
  };
  settings_for =
    value:
    cymenixos.filling {
      type = grub_efi.settings;
      inherit value;
    };
  settings = settings_for { efi_system = system_location; };
  system_file_system = {
    mount_point = "/efi";
    root = "";
    mount_stage = "start";
    firmware_drivers = [ ];
    entries = system_location;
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
      ligatures = true;
      icons = false;
    };
  };
  flavor_dependencies = {
    realizations.boot = [ ];
    flavors.settings.default_flavor = "desktop";
    themes = { };
    fonts.monospace = { };
  };
  themed_dependencies = {
    realizations.boot = [ ];
    flavors.settings.default_flavor = "desktop";
    themes.desktop = catppuccin_theme;
    fonts.monospace.desktop = monospace_font;
  };
  look_for =
    appearance:
    let
      result =
        (themed_outcome_for (settings_for {
          efi_system = system_location;
          inherit appearance;
        }))
          "efi_application";
      inherit (result.interface.menu) header;
      boot_invocations = result.interface.phases.boot;
      invocation_target =
        invocation:
        let
          last_index = length invocation.arguments - 1;
        in
        baseNameOf (elemAt invocation.arguments last_index).text;
      appearance_targets = map invocation_target boot_invocations;
      font_presence = invocation: invocation_target invocation == "font.pf2";
      font_invocations = filter font_presence boot_invocations;
      font_source = invocation: (elemAt invocation.arguments 2).text;
      font_sources = map font_source font_invocations;
      port_font_presence = source: match ".*-grub-font.pf2" source != null;
    in
    {
      theme =
        match ".*set theme=/boot/cymenixos/grub/theme/theme.txt.*" header != null;
      font = match ".*loadfont /boot/cymenixos/grub/font.pf2.*" header != null;
      font_sources = map port_font_presence font_sources;
      inherit appearance_targets;
    };
  boot_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  bootloader_view =
    result:
    result
    // {
      interface = builtins.head result.interface.realization.bootloader;
    };
  received_outcome_for =
    boot_values: stated_settings: start:
    bootloader_view (
      grub_efi.implementation {
        node = {
          files.retention = null;
          menu.timeout = 0;
        };
        settings = stated_settings;
        dependencies = flavor_dependencies // {
          realizations.boot = map boot_offer boot_values;
          firmware = { inherit start; };
        };
      }
    );
  outcome_for =
    stated_settings: file_systems:
    received_outcome_for [ { inherit file_systems; } ] stated_settings;
  themed_outcome_for =
    stated_settings: start:
    bootloader_view (
      grub_efi.implementation {
        node = {
          files.retention = null;
          menu.timeout = 0;
        };
        settings = stated_settings;
        dependencies = themed_dependencies // {
          realizations.boot = map boot_offer [
            { file_systems = [ system_file_system ]; }
          ];
          firmware.start = start;
        };
      }
    );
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
      appearance_targets = [
        "grub"
        "font.pf2"
        "theme"
      ];
    };
  }
  {
    name = "the absence of the theme and the font in the appearance retains the menu of GRUB";
    outcome = look_for {
      theme = null;
      fonts.monospace = null;
    };
    expectation = {
      theme = false;
      font = false;
      font_sources = [ ];
      appearance_targets = [ ];
    };
  }
  {
    name = "stated colours and a stated font win over the theme and the font of the flavor";
    outcome = look_for {
      colors.text = "white/black";
      font = "/grub/unicode.pf2";
    };
    expectation = {
      theme = false;
      font = true;
      font_sources = [ false ];
      appearance_targets = [
        "grub"
        "font.pf2"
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
          efi_system = system_location;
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
