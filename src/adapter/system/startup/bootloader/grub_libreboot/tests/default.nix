{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elem
    foldl'
    head
    match
    ;
  inherit (cymenixos) filling type;
  ports = {
    system.startup.bootloader = {
      key = "system.startup.bootloader";
      dependencies = { };
    };
    system.hardware.firmware.platform.key = "system.hardware.firmware.platform";
    flavors.base.hierarchy.key = "flavors.(flavor).base.hierarchy";
  };
  lib = {
    concatMapStrings =
      function: elements: concatStringsSep "" (map function elements);
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    optionalString = condition: text: if condition then text else "";
    unique =
      elements:
      let
        keep = kept: element: if elem element kept then kept else kept ++ [ element ];
      in
      foldl' keep [ ] elements;
  };
  grub_libreboot = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        coreutils = "/coreutils";
        libarchive = "/libarchive";
        writeText = name: text: "${name}\n${text}";
      };
    };
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = grub_libreboot.settings;
        inherit value;
      }
    );
  files = {
    directory = "/boot/cymenixos";
    mount_point = "/";
  };
  appearance_exception = filling {
    type = cymenixos.appearance.structures.exception;
    value = { };
  };
  minimal = {
    submenus = [ ];
    appearance = {
      graphics_modes = [ ];
      font = null;
      background_image = null;
      menu_theme = null;
      inherit (appearance_exception) theme fonts;
      colors = {
        normal = null;
        highlight = null;
        menu = {
          normal = null;
          highlight = null;
        };
      };
    };
    menu = {
      fallback.depth = 9;
      entries = {
        firmware_setup = {
          presence = "inclusion";
          title = "Firmware setup";
        };
        restart = {
          presence = "inclusion";
          title = "Restart";
        };
      };
    };
    entry_commands = [ ];
    signature = null;
  };
  outcome =
    {
      settings ? { },
      early_files ? [ ],
      stated_files ? files,
      start ? "grub_configuration",
    }:
    grub_libreboot.implementation {
      node = {
        files = stated_files;
        menu.timeout = 5;
      };
      settings = minimal // settings;
      contributions = map (early_file: { early_files = [ early_file ]; }) early_files;
      dependencies = {
        firmware = { inherit start; };
        flavors.settings.default_flavor = "desktop";
        themes = { };
        fonts.monospace = { };
      };
    };
  early_file = {
    path = "/swap/resumption";
    source = "/var/lib/swap/resumption";
  };
  submenu = {
    title = "Archive";
    menu_path = "/boot/archive/grub.cfg";
  };
  step_names =
    result:
    map (step: step.name) (head result.contributions).value.steps.transition;
  boot_step_names =
    result: map (step: step.name) (head result.contributions).value.steps.boot;
in
[
  {
    name = "a grub_libreboot belongs to the bootloader and reaches the hierarchy";
    outcome = {
      port = grub_libreboot.port.key;
      inherit (grub_libreboot) name;
      receivers = map (receiver: receiver.key) grub_libreboot.receivers;
    };
    expectation = {
      port = "system.startup.bootloader";
      name = "grub_libreboot";
      receivers = [ "flavors.(flavor).base.hierarchy" ];
    };
  }
  {
    name = "a grub_libreboot has no submenu, no look, no command and no signature by default";
    outcome = filling {
      type = grub_libreboot.settings;
      value = { };
    };
    expectation = minimal;
  }
  {
    name = "a theme shows png images unless it states its formats";
    outcome =
      (filling {
        type = grub_libreboot.settings;
        value.appearance.menu_theme = {
          directory = "/themes/dark";
          fonts = [ ];
        };
      }).appearance.menu_theme.image_formats;
    expectation = [ "png" ];
  }
  {
    name = "settings with a submenu, a theme and a command conform";
    outcome = errors {
      submenus = [ submenu ];
      appearance = {
        graphics_modes = [ "auto" ];
        font = "/fonts/unicode.pf2";
        background_image = "/images/menu.png";
        menu_theme = {
          directory = "/themes/dark";
          fonts = [ "bold.pf2" ];
          image_formats = [
            "png"
            "jpeg"
          ];
        };
      };
      entry_commands = [ "echo loading" ];
    };
    expectation = [ ];
  }
  {
    name = "a submenu without its path misses a field";
    outcome = errors { submenus = [ { title = "Archive"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an image format beside png and jpeg is a type mismatch";
    outcome = errors {
      appearance.menu_theme = {
        directory = "/themes/dark";
        fonts = [ ];
        image_formats = [ "gif" ];
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a theme without its directory misses a field";
    outcome = errors { appearance.menu_theme.fonts = [ ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a font that is a number is a type mismatch";
    outcome = errors { appearance.font = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting beside the submenus, the look and the commands is unknown";
    outcome = errors { splash = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the menu is the file /boot/grub/grub.cfg of the payload";
    outcome = (outcome { }).interface.menu.path;
    expectation = "/boot/grub/grub.cfg";
  }
  {
    name =
      "the header of a minimal menu names the timeout, the entry Restart and the entry after it"
      + " as the default";
    outcome = (outcome { }).interface.menu.header;
    expectation = ''
      set timeout=5
      set fallback="2 3 4 5 6 7 8 9 10 0"
      set default=1
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name = "an entry keeps the graphics mode, loads the kernel and the initramfs";
    outcome = (outcome { }).interface.menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        set gfxpayload=keep
        linux @kernel@ @parameters@
        if ! initrd @initramfs@; then
          linux /boot/cymenixos/refused
        fi
      }
    '';
  }
  {
    name = "an entry command runs before the kernel loads";
    outcome =
      (outcome {
        settings.entry_commands = [
          "echo loading"
          "sleep 1"
        ];
      }).interface.menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        set gfxpayload=keep
        echo loading
        sleep 1
        linux @kernel@ @parameters@
        if ! initrd @initramfs@; then
          linux /boot/cymenixos/refused
        fi
      }
    '';
  }
  {
    name = "a submenu comes first in the menu and leaves the newest entry default";
    outcome = (outcome { settings.submenus = [ submenu ]; }).interface.menu.header;
    expectation = ''
      set timeout=5
      set fallback="3 4 5 6 7 8 9 10 11 1"
      set default=2
      submenu "Archive" {
        configfile /boot/archive/grub.cfg
      }
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name = "the default entry follows as many submenus as the menu has";
    outcome =
      (outcome {
        settings.submenus = [
          submenu
          (submenu // { title = "Rescue"; })
        ];
      }).interface.menu.header;
    expectation = ''
      set timeout=5
      set fallback="4 5 6 7 8 9 10 11 12 2"
      set default=3
      submenu "Archive" {
        configfile /boot/archive/grub.cfg
      }
      submenu "Rescue" {
        configfile /boot/archive/grub.cfg
      }
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name = "the interface states the files of the bootloader as they are";
    outcome =
      (outcome {
        stated_files = {
          directory = "/boot/cymenixos";
          mount_point = "/boot";
        };
      }).interface.files;
    expectation = {
      directory = "/boot/cymenixos";
      mount_point = "/boot";
      growths = [ ];
    };
  }
  {
    name = "a menu without early files and a look empties its environment at the start alone";
    outcome = map (contribution: {
      inherit (contribution.value.steps) transition boot signature;
      start = map (step: step.name) contribution.value.steps.start;
    }) (outcome { }).contributions;
    expectation = [
      {
        transition = [ ];
        boot = [ ];
        signature = [ ];
        start = [ "boot_environment" ];
      }
    ];
  }
  {
    name = "an early file adds the archive behind the image of the initramfs";
    outcome =
      (outcome { early_files = [ early_file ]; }).interface.menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        set gfxpayload=keep
        linux @kernel@ @parameters@
        if [ -f /boot/cymenixos/early_files/initramfs.cpio ]; then
          if ! initrd @initramfs@ /boot/cymenixos/early_files/initramfs.cpio; then
            linux /boot/cymenixos/refused
          fi
        else
          if ! initrd @initramfs@; then
            linux /boot/cymenixos/refused
          fi
        fi
      }
    '';
  }
  {
    name = "the archive is named relative to the mount point of the boot files";
    outcome =
      (outcome {
        early_files = [ early_file ];
        stated_files = {
          directory = "/boot/cymenixos";
          mount_point = "/boot";
        };
      }).interface.menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        set gfxpayload=keep
        linux @kernel@ @parameters@
        if [ -f /cymenixos/early_files/initramfs.cpio ]; then
          if ! initrd @initramfs@ /cymenixos/early_files/initramfs.cpio; then
            linux /cymenixos/refused
          fi
        else
          if ! initrd @initramfs@; then
            linux /cymenixos/refused
          fi
        fi
      }
    '';
  }
  {
    name = "an early file adds the step of the archive to the transition";
    outcome = step_names (outcome {
      early_files = [ early_file ];
    });
    expectation = [ "early_archive" ];
  }
  {
    name = "an early file adds the step of the archive to the boot as well";
    outcome = boot_step_names (outcome {
      early_files = [ early_file ];
    });
    expectation = [ "early_archive" ];
  }
  {
    name = "the transition steps reach the hierarchy alone";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome {
          early_files = [ early_file ];
        }).contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "a font adds its look to the menu and its steps to the transition";
    outcome =
      let
        result = outcome {
          settings.appearance = minimal.appearance // {
            font = "/fonts/unicode.pf2";
            graphics_modes = [ "auto" ];
          };
        };
      in
      {
        look =
          match ".*loadfont /boot/cymenixos/grub/font.pf2.*" result.interface.menu.header
          != null;
        steps = step_names result;
      };
    expectation = {
      look = true;
      steps = [
        "appearance_directory"
        "appearance_font"
      ];
    };
  }
  {
    name = "the look comes before the submenus, the steps of the look before the archive";
    outcome =
      let
        result = outcome {
          settings = {
            appearance = minimal.appearance // {
              background_image = "/images/menu.png";
            };
            submenus = [ submenu ];
          };
          early_files = [ early_file ];
        };
        inherit (result.interface.menu) header;
      in
      {
        look_first = match ".*insmod png.*submenu \"Archive\".*" header != null;
        steps = step_names result;
      };
    expectation = {
      look_first = true;
      steps = [
        "appearance_directory"
        "appearance_background"
        "early_archive"
      ];
    };
  }
  {
    name = "grub_libreboot depends on the platform of the firmware";
    outcome = grub_libreboot.dependencies.firmware.port.key;
    expectation = "system.hardware.firmware.platform";
  }
  {
    name = "a firmware that starts the boot sector is an error";
    outcome =
      map cymenixos.error.description
        (outcome { start = "boot_sector"; }).errors;
    expectation = [
      (
        "adapter: expected a firmware that starts the grub_configuration, "
        + "found a firmware that starts the boot_sector"
      )
    ];
  }
  {
    name =
      "a bootloader with an error keeps its interface, so the ports that read it report"
      + " their own errors instead of failing";
    outcome = (outcome { start = "boot_sector"; }).interface.installation;
    expectation = {
      disk = null;
      optical_disc = null;
    };
  }
]
