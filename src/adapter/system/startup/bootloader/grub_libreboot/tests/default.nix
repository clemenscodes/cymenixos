{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elem
    foldl'
    match
    ;
  inherit (cymenixos) filling type;
  ports = {
    system.startup.bootloader = {
      key = "system.startup.bootloader";
      dependencies = { };
    };
    system.hardware.firmware.platform.key = "system.hardware.firmware.platform";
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
        retain =
          retained: element:
          if elem element retained then retained else retained ++ [ element ];
      in
      foldl' retain [ ] elements;
  };
  grub_libreboot = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        coreutils = "/coreutils";
        libarchive = "/libarchive";
        writeText = name: text: "${name}\n${text}";
        writeShellApplication = application: "/${application.name}";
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
        text = null;
        highlight = null;
        menu = {
          text = null;
          highlight = null;
        };
      };
    };
    menu = {
      fallback.depth = 9;
      entries = {
        firmware_setup.title = "Firmware setup";
        restart.title = "Restart";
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
      start ? "menu_file",
    }:
    bootloader_view (
      grub_libreboot.implementation {
        node = {
          files.retention = null;
          menu.timeout = 5;
        };
        settings = minimal // { files = stated_files; } // settings;
        dependencies = {
          realizations.boot = map (early_file: {
            path = [ "provider" ];
            entry_names = { };
            value.early_files = [ early_file ];
          }) early_files;
          firmware = { inherit start; };
          flavors.settings.default_flavor = "desktop";
          themes = { };
          fonts.monospace = { };
        };
      }
    );
  bootloader_view =
    result:
    result
    // {
      interface = builtins.head result.interface.realization.bootloader;
    };
  early_file = {
    path = "/swap/resumption";
    source = "/var/lib/swap/resumption";
  };
  submenu = {
    title = "Archive";
    menu_path = "/boot/archive/grub.cfg";
  };
  program_names =
    invocations: map (invocation: baseNameOf invocation.program) invocations;
  transition_programs = result: program_names result.interface.phases.transition;
  boot_programs = result: program_names result.interface.phases.boot;
in
[
  {
    name = "a grub_libreboot belongs to the bootloader and states its phases in its interface";
    outcome = {
      port = grub_libreboot.port.key;
      inherit (grub_libreboot) name;
    };
    expectation = {
      port = "system.startup.bootloader";
      name = "grub_libreboot";
    };
  }
  {
    name =
      "a grub_libreboot retains its boot files in /boot/cymenixos and has no submenu, no look,"
      + " no command and no signature by default";
    outcome = filling {
      type = grub_libreboot.settings;
      value = { };
    };
    expectation = minimal // {
      inherit files;
    };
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
    name = "an entry retains the graphics mode, loads the kernel and the initramfs";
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
    name = "the bootloader offers the files of its settings as they are";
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
      retention = null;
      growths = [ ];
    };
  }
  {
    name = "a menu without early files and a look empties its environment at the start alone";
    outcome = [
      (
        let
          phases = (outcome { }).interface.phases;
        in
        {
          inherit (phases) transition boot signature;
          start = program_names phases.start;
        }
      )
    ];
    expectation = [
      {
        transition = [ ];
        boot = [ ];
        signature = [ ];
        start = [ "boot-environment" ];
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
    name = "an early file adds the writer of the archive to the transition";
    outcome = transition_programs (outcome {
      early_files = [ early_file ];
    });
    expectation = [ "early-archive-writer" ];
  }
  {
    name = "an early file adds the writer of the archive to the boot as well";
    outcome = boot_programs (outcome {
      early_files = [ early_file ];
    });
    expectation = [ "early-archive-writer" ];
  }
  {
    name = "a font adds its look to the menu and its copies to the transition";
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
        programs = transition_programs result;
      };
    expectation = {
      look = true;
      programs = [
        "install"
        "cp"
      ];
    };
  }
  {
    name = "the look comes before the submenus, the copies of the look before the archive";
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
        programs = transition_programs result;
      };
    expectation = {
      look_first = true;
      programs = [
        "install"
        "cp"
        "early-archive-writer"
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
        "adapter: expected a firmware that starts the menu_file, "
        + "found a firmware that starts the boot_sector"
      )
    ];
  }
  {
    name =
      "a bootloader with an error retains its interface, so the ports that read it report"
      + " their own errors instead of failing";
    outcome = (outcome { start = "boot_sector"; }).interface.installation;
    expectation = {
      disk = null;
      optical_disc = null;
    };
  }
]
