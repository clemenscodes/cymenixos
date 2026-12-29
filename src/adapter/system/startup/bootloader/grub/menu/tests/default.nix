{ cymenixos, ... }:
let
  inherit (builtins) attrNames match;
  inherit (cymenixos) filling structure;
  grub_menu = cymenixos.tree.families."system/startup/bootloader/grub".menu;
  settings_structure = structure "grub menu" grub_menu.settings_fields;
  boot_files = {
    directory = "/boot/cymenixos";
    mount_point = "/boot/";
  };
  fill =
    value:
    filling {
      type = settings_structure;
      value = {
        files = boot_files;
      }
      // value;
    };
  node = {
    files.retention = null;
    menu.timeout = 3;
  };
  dependencies = {
    flavors.settings.default_flavor = "desktop";
    themes = { };
    fonts.monospace = { };
  };
  startup_signature.signing.file = "/nix/store/a-signing/bin/boot-signature";
  outcome =
    value: boot_values:
    grub_menu.outcome {
      inherit
        node
        boot_values
        dependencies
        startup_signature
        ;
      settings = fill value;
    };
  plain_outcome = outcome { } [ ];
  inherit (plain_outcome.work) menu;
  submenu_outcome = outcome {
    submenus = [
      {
        title = "NixOS";
        menu_path = "/boot/nixos/grub.cfg";
      }
    ];
  } [ ];
  firmware_setup_header =
    value:
    (grub_menu.outcome {
      inherit node dependencies;
      boot_values = [ ];
      settings = fill value;
      firmware_setup = true;
    }).work.menu.header;
  early_file = {
    path = "/etc/secret.key";
    source = "/secret.key";
  };
  early_outcome = outcome { } [ { early_files = [ early_file ]; } ];
  signed_outcome = outcome {
    signature.public_keys = [ "/keys/card.gpg" ];
  } [ { early_files = [ early_file ]; } ];
  signed_phases = signed_outcome.work.phases;
  program_names =
    invocations: map (invocation: baseNameOf invocation.program) invocations;
  entry_boot_values = [ { firmware_entries = [ "eac" ]; } ];
  efi_entry_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = entry_boot_values;
    settings = fill { };
    efi_system_directory = "/efi";
  };
  efi_entry_phases = efi_entry_outcome.work.phases;
  bare_entry_outcome = outcome { } entry_boot_values;
  early_entry_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = entry_boot_values ++ [ { early_files = [ early_file ]; } ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  firmware_menu = efi_entry_outcome.work.menu.firmware;
  entryless_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = [ ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  entryless_phases = entryless_outcome.work.phases;
  selection_directory = "/nix/store/[^/]*-firmware-selection-eac/bin";
  selection_pattern = "${selection_directory}/firmware-selection-eac";
  presence = pattern: text: match pattern text != null;
  boot_drivers = [
    "/volume/volume_driver_x64.efi"
    "/efifs/ext2_x64.efi"
    "/volume/volume_driver_x64.efi"
  ];
  driver_file_systems = [
    {
      mount_point = "/boot/";
      root = "";
      firmware_drivers = boot_drivers;
    }
    {
      mount_point = "/";
      root = "";
      firmware_drivers = [ "/efifs/zfs_x64.efi" ];
    }
  ];
  driver_boot_values = [ { file_systems = driver_file_systems; } ];
  driver_outcome = grub_menu.outcome {
    inherit node dependencies startup_signature;
    boot_values = driver_boot_values;
    settings = fill { signature.public_keys = [ "/keys/card.gpg" ]; };
    confirmed_drivers = [
      "volume_driver_x64.efi"
      "ext2_x64.efi"
    ];
    efi_system_directory = "/efi";
  };
  driver_invocations = driver_outcome.work.phases.signature;
  unconfirmed_outcome =
    confirmed_drivers:
    grub_menu.outcome {
      inherit node dependencies startup_signature;
      boot_values = driver_boot_values;
      settings = fill { signature.public_keys = [ "/keys/card.gpg" ]; };
      inherit confirmed_drivers;
      efi_system_directory = "/efi";
    };
  unconfirmed_programs =
    confirmed_drivers:
    program_names (unconfirmed_outcome confirmed_drivers).work.phases.signature;
  inherit (cymenixos.linux) load_option;
  firmware_driver = import ../firmware_driver {
    inherit (cymenixos) packages process;
    inherit load_option;
  };
  driverless_part = firmware_driver.drivers {
    efi_system_directory = "/efi";
    images = [ ];
  };
  boot_reading =
    file_systems:
    grub_menu.file_reading {
      inherit file_systems;
      mount_point = "/boot/";
    };
  dataset_file_systems = [
    {
      mount_point = "/boot/";
      root = "/boot@";
      firmware_drivers = [ "/efifs/zfs_x64.efi" ];
    }
  ];
  dataset_template = dataset_outcome.work.menu.entry_template;
  dataset_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = [ { file_systems = dataset_file_systems; } ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  bios_driver_outcome = outcome {
    signature.public_keys = [ "/keys/card.gpg" ];
  } driver_boot_values;
  bios_driver_invocations = bios_driver_outcome.work.phases.signature;
  identified_file_systems = [
    (
      builtins.head dataset_file_systems
      // {
        identity = {
          kind = "label";
          value = "boot";
        };
      }
    )
  ];
  identified_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = [ { file_systems = identified_file_systems; } ];
    settings = fill { };
  };
  root_files_outcome = grub_menu.outcome {
    inherit node dependencies;
    boot_values = [ { file_systems = driver_file_systems; } ];
    settings = fill {
      files = boot_files // {
        mount_point = "/";
      };
    };
  };
in
[
  {
    name =
      "boot files whose mount point is not the file system that contains them are refused,"
      + " since the menu and the programs of the boot files would name the wrong file system";
    outcome = map cymenixos.error.description root_files_outcome.errors;
    expectation = [
      (
        "files.mount_point: expected the mount point of the file system that contains"
        + " /boot/cymenixos, found another mount point, while /boot/cymenixos is in the file"
        + " system at /boot"
      )
      (
        "files.mount_point: expected the mount point of the file system that contains"
        + " /boot/grub, found another mount point, while /boot/grub is in the file system at"
        + " /boot"
      )
    ];
  }
  {
    name =
      "the menu hands the core image the identity of the file system of the boot files, and a"
      + " declared file system of the boot files without one is an error, unlike boot files"
      + " outside every declared file system";
    outcome = {
      identity = identified_outcome.menu_search_identity;
      identified_errors = identified_outcome.menu_search_errors;
      anonymous_errors = map cymenixos.error.description dataset_outcome.menu_search_errors;
      undeclared_errors = plain_outcome.menu_search_errors;
    };
    expectation = {
      identity = {
        kind = "label";
        value = "boot";
      };
      identified_errors = [ ];
      anonymous_errors = [
        (
          "files.mount_point: expected a file system of the boot files that states the identity"
          + " by which GRUB finds it, found the file system at /boot/ without an identity"
        )
      ];
      undeclared_errors = [ ];
    };
  }
  {
    name =
      "the menu searches its boot files first on the device the file system of the boot files"
      + " names, such as the volume of LVM beneath a pool of ZFS";
    outcome =
      (grub_menu.file_reading {
        file_systems = [
          {
            mount_point = "/boot";
            root = "/boot@";
            mount_stage = "initramfs";
            firmware_drivers = [ ];
            boot_device = "lvm/system-files";
          }
        ];
        mount_point = "/boot";
      }).boot_device;
    expectation = "lvm/system-files";
  }
  {
    name =
      "a set of drivers the owner never confirmed on this firmware is neither written nor "
      + "registered, and the registration removes every driver of earlier generations";
    outcome = map unconfirmed_programs [
      [ ]
      [ "ext2_x64.efi" ]
      [
        "ext2_x64.efi"
        "volume_driver_x64.efi"
      ]
    ];
    expectation = [
      [
        "boot-signature-files"
        "firmware-entry-removal"
        "firmware-driver-registration"
      ]
      [
        "boot-signature-files"
        "firmware-entry-removal"
        "firmware-driver-registration"
      ]
      [
        "boot-signature-files"
        "firmware-entry-removal"
        "firmware-driver-registration"
      ]
    ];
  }
  {
    name =
      "with a signature only the boot packs the archive of the early files, "
      + "which the signature then signs, and an activation leaves it as it is";
    outcome = {
      transition = program_names signed_phases.transition;
      boot = program_names signed_phases.boot;
      signature = program_names signed_phases.signature;
    };
    expectation = {
      transition = [ ];
      boot = [ "early-archive-writer" ];
      signature = [ "boot-signature-files" ];
    };
  }
  {
    name =
      "the menu of GRUB states its boot files, its submenus, its menu, its appearance, its entry"
      + " commands and its signature";
    outcome = attrNames grub_menu.settings_fields;
    expectation = [
      "appearance"
      "entry_commands"
      "files"
      "menu"
      "signature"
      "submenus"
    ];
  }
  {
    name = "GRUB reads the boot files from a pool of ZFS only of the compatibility grub";
    outcome = plain_outcome.work.pool_compatibilities;
    expectation.zfs = "grub";
  }
  {
    name =
      "the menu lives at the path of GRUB and the boot files retain their settings, their"
      + " retention and their growths";
    outcome = {
      inherit (menu) path;
      inherit (plain_outcome.work) files;
    };
    expectation = {
      path = "/boot/grub/grub.cfg";
      files =
        boot_files
        // node.files
        // {
          growths = [ ];
        };
    };
  }
  {
    name = "GRUB searches its menu below the mount point of the boot files";
    outcome = plain_outcome.menu_search_path;
    expectation = "/grub/grub.cfg";
  }
  {
    name =
      "a menu without submenus states its timeout, the entry Restart first and the entry after it"
      + " as the default, and falls back to the later entries and to Restart last";
    outcome = menu.header;
    expectation = ''
      set timeout=3
      set fallback="2 3 4 5 6 7 8 9 10 0"
      set default=1
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name = "a menu of UEFI opens the firmware setup and the first entry after it is the default";
    outcome = firmware_setup_header { };
    expectation = ''
      set timeout=3
      set fallback="3 4 5 6 7 8 9 10 11 1"
      set default=2
      menuentry "Firmware setup" {
        if [ "$grub_platform" = "efi" ]; then
          fwsetup
        fi
        echo "grub: no firmware setup"
        sleep 5
      }
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name =
      "the menu falls back through nine later entries and retains the firmware setup and"
      + " Restart by default";
    outcome = (fill { }).menu;
    expectation = {
      fallback.depth = 9;
      entries = {
        firmware_setup.title = "Firmware setup";
        restart.title = "Restart";
      };
    };
  }
  {
    name = "a declared depth of the fallback reaches the header";
    outcome = (outcome { menu.fallback.depth = 2; } [ ]).work.menu.header;
    expectation = ''
      set timeout=3
      set fallback="2 3 0"
      set default=1
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name =
      "a menu without the firmware setup and Restart starts its first entry and falls back"
      + " to the later entries alone";
    outcome = firmware_setup_header {
      menu.entries = {
        firmware_setup = null;
        restart = null;
      };
    };
    expectation = ''
      set timeout=3
      set fallback="1 2 3 4 5 6 7 8 9"
    '';
  }
  {
    name = "a menu without a fallback states none";
    outcome =
      (outcome {
        menu = {
          fallback.depth = 0;
          entries.restart = null;
        };
      } [ ]).work.menu.header;
    expectation = ''
      set timeout=3
    '';
  }
  {
    name = "a declared title names the firmware setup and Restart";
    outcome =
      match ".*menuentry \"Setup\" \\{.*menuentry \"Reboot\" --id restart.*"
        (firmware_setup_header {
          menu.entries = {
            firmware_setup.title = "Setup";
            restart.title = "Reboot";
          };
        });
    expectation = [ ];
  }
  {
    name = "an entry of the menu is left out by null, never by a field presence";
    outcome = map (entry: entry.variant) (
      cymenixos.type.errors {
        type = settings_structure;
        value.menu.entries.restart.presence = "omission";
      }
    );
    expectation = [ "field_excess" ];
  }
  {
    name = "a submenu loads its menu and the first entry after the submenus is the default";
    outcome = submenu_outcome.work.menu.header;
    expectation = ''
      set timeout=3
      set fallback="3 4 5 6 7 8 9 10 11 1"
      set default=2
      submenu "NixOS" {
        configfile /boot/nixos/grub.cfg
      }
      menuentry "Restart" --id restart {
        reboot
      }
    '';
  }
  {
    name =
      "the selection retains the fallback of the header and, for the entry that cymenixos next"
      + " chose, falls back to the default entry first";
    outcome = menu.selection_template;
    expectation = ''
      set default="@default@"
      load_env --file /grub/grubenv --skip-sig next_entry
      if [ -n "''${next_entry}" ]; then
        set default="''${next_entry}"
        set fallback="1 2 3 4 5 6 7 8 9 10 0"
        set next_entry=
        save_env --file /grub/grubenv next_entry
      fi
    '';
  }
  {
    name = "an entry without early files loads the initramfs alone";
    outcome = menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        set gfxpayload=keep
        linux @kernel@ @parameters@
        if ! initrd @initramfs@; then
          linux /cymenixos/refused
        fi
      }
    '';
  }
  {
    name =
      "a menu without appearance and early files on a boot file system of its own "
      + "runs nothing at its boot";
    outcome = program_names plain_outcome.work.phases.boot;
    expectation = [ ];
  }
  {
    name = "an entry with early files loads their archive where it exists";
    outcome = presence (
      ".*if \\[ -f /cymenixos/early_files/initramfs.cpio ];.*"
      + "initrd @initramfs@ /cymenixos/early_files/initramfs.cpio.*"
    ) early_outcome.work.menu.entry_template;
    expectation = true;
  }
  {
    name = "early files offer nothing, the bootloader states the invocations of their archive";
    outcome = early_outcome.work.realization or { };
    expectation = { };
  }
  {
    name = "the interface states the writer of the archive only where early files exist";
    outcome = {
      plain_archive = plain_outcome.work.early_archive;
      early = early_outcome.work.early_archive.writer != null;
    };
    expectation = {
      plain_archive = null;
      early = true;
    };
  }
  {
    name = "a GRUB of UEFI writes the entry of a flavor in the firmware and offers its selection";
    outcome = {
      signature = program_names efi_entry_phases.signature;
      inherit (efi_entry_outcome) errors;
      selection = presence selection_pattern efi_entry_outcome.work.firmware_selections.eac;
    };
    expectation = {
      signature = [
        "firmware-entry-eac"
        "firmware-entry-removal"
        "firmware-driver-registration"
      ];
      errors = [ ];
      selection = true;
    };
  }
  {
    name =
      "the menu of a GRUB of UEFI starts every generation of a flavor of the firmware through"
      + " bootnext, with a block of Boot numbers of that flavor and the list of its generations";
    outcome = {
      inherit (firmware_menu) flavors list_path;
    };
    expectation = {
      flavors.eac = 237;
      list_path = "/boot/grub/firmware-entries";
    };
  }
  {
    name =
      "a menu whose starts something seals for verifies every start against its prediction and"
      + " checks the prediction of the next default start after the sealing, last in the"
      + " signature";
    outcome =
      let
        argument_name =
          argument:
          let
            name = baseNameOf argument.text;
            store_name = builtins.match "[a-z0-9]{32}-(.*)" name;
          in
          if store_name == null then name else builtins.head store_name;
        sealed_outcome = grub_menu.outcome {
          inherit node dependencies;
          boot_values = [
            {
              firmware_entries = [ "eac" ];
              measured_programs = [
                {
                  sealing = "/nix/store/a-sealing/bin/endpoint-sealing";
                  verification = "/nix/store/a-verification/bin/endpoint-verification";
                }
              ];
            }
          ];
          settings = fill { };
          efi_system_directory = "/efi";
        };
        sealed_phases = sealed_outcome.work.phases;
        invocation_summary = invocation: {
          program = baseNameOf invocation.program;
          arguments = map argument_name invocation.arguments;
        };
      in
      {
        start = map invocation_summary sealed_phases.start;
        signature = map invocation_summary sealed_phases.signature;
        unsealed_programs = program_names efi_entry_phases.start;
      };
    expectation = {
      start = [
        {
          program = "boot-environment";
          arguments = [
            "grubenv"
            "grubenv"
          ];
        }
        {
          program = "firmware-attempt";
          arguments = [ ];
        }
        {
          program = "endpoint-verification";
          arguments = [
            "boot-starts"
            "start"
          ];
        }
      ];
      signature = [
        {
          program = "endpoint-sealing";
          arguments = [ "boot-starts" ];
        }
        {
          program = "firmware-entry-eac";
          arguments = [ ];
        }
        {
          program = "firmware-entry-removal";
          arguments = [ ];
        }
        {
          program = "firmware-driver-registration";
          arguments = [ ];
        }
        {
          program = "endpoint-verification";
          arguments = [
            "boot-starts"
            "check"
          ];
        }
      ];
      unsealed_programs = [
        "boot-environment"
        "firmware-attempt"
      ];
    };
  }
  {
    name =
      "a start of a machine with a firmware flavor removes the attempt of bootnext in the start of"
      + " the bootloader, after every mount and every start the flavor offers, so GRUB starts the"
      + " entry of the firmware again at the next start";
    outcome = program_names efi_entry_outcome.work.phases.start;
    expectation = [
      "boot-environment"
      "firmware-attempt"
    ];
  }
  {
    name =
      "an entry of a firmware flavor starts its generation through GRUB where bootnext finds no"
      + " entry or the firmware refuses BootNext";
    outcome = firmware_menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        bootnext @boot_index@
        set gfxpayload=keep
        linux @kernel@ @parameters@
        if ! initrd @initramfs@; then
          linux /cymenixos/refused
        fi
      }
    '';
  }
  {
    name = "a GRUB without a flavor of the firmware states no firmware in its menu";
    outcome = entryless_outcome.work.menu.firmware;
    expectation = null;
  }
  {
    name =
      "a firmware start beside early files is refused, since the firmware hands its kernel the"
      + " initramfs alone";
    outcome = map (stated_error: stated_error.variant) early_entry_outcome.errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a GRUB without an EFI system partition refuses a firmware entry";
    outcome = map (stated_error: stated_error.variant) bare_entry_outcome.errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "a GRUB of UEFI without a firmware entry removes every entry a flavor no longer states, "
      + "and every driver of the firmware no file system states";
    outcome = program_names entryless_phases.signature;
    expectation = [
      "firmware-entry-removal"
      "firmware-driver-registration"
    ];
  }
  {
    name =
      "a GRUB of UEFI writes the drivers of its boot files before the signature, which signs "
      + "them with GRUB, and registers them in the firmware after it";
    outcome = program_names driver_invocations;
    expectation = [
      "firmware-driver-copy"
      "boot-signature-files"
      "firmware-entry-removal"
      "firmware-driver-registration"
    ];
  }
  {
    name =
      "the firmware loads the drivers of the file system of the boot files alone, each once, "
      + "the volume driver before the driver of the file system, and reads the boot files";
    outcome = boot_reading driver_file_systems;
    expectation = {
      root = "";
      reading = true;
      boot_device = null;
      identity = null;
      format = null;
      source = null;
      declaration_presence = true;
      images = [
        "/volume/volume_driver_x64.efi"
        "/efifs/ext2_x64.efi"
      ];
    };
  }
  {
    name = "vfat on a partition needs no driver, and the firmware still reads the boot files there";
    outcome = boot_reading [
      {
        mount_point = "/boot/";
        root = "";
        firmware_drivers = [ ];
      }
    ];
    expectation = {
      root = "";
      reading = true;
      boot_device = null;
      identity = null;
      format = null;
      source = null;
      declaration_presence = true;
      images = [ ];
    };
  }
  {
    name =
      "boot files on a file system the firmware cannot see, or on none it knows, "
      + "are read by no driver";
    outcome = map boot_reading [
      [
        {
          mount_point = "/boot/";
          root = "/boot";
          firmware_drivers = null;
        }
      ]
      [ ]
    ];
    expectation = [
      {
        root = "/boot";
        reading = false;
        boot_device = null;
        identity = null;
        format = null;
        source = null;
        declaration_presence = true;
        images = [ ];
      }
      {
        root = "";
        reading = false;
        boot_device = null;
        identity = null;
        format = null;
        source = null;
        declaration_presence = false;
        images = [ ];
      }
    ];
  }
  {
    name =
      "boot files on a dataset of ZFS put its root before every path of the menu of GRUB, "
      + "as GRUB names a file of a dataset";
    outcome = {
      inherit (dataset_outcome) menu_search_path;
      kernel = presence ".*linux /boot@@kernel@ .*" dataset_template;
      initramfs = presence ".*initrd /boot@@initramfs@.*" dataset_template;
    };
    expectation = {
      menu_search_path = "/boot@/grub/grub.cfg";
      kernel = true;
      initramfs = true;
    };
  }
  {
    name =
      "a machine without drivers writes nothing and its registration "
      + "removes every driver of earlier generations";
    outcome = {
      copy = program_names driverless_part.copy_invocations;
      registration = program_names driverless_part.registration_invocations;
    };
    expectation = {
      copy = [ ];
      registration = [ "firmware-driver-registration" ];
    };
  }
  {
    name =
      "the start empties the environment block through boot-environment, which writes it only "
      + "where the menu exists, so a system without boot files, as the one in memory, starts";
    outcome = program_names plain_outcome.work.phases.start;
    expectation = [ "boot-environment" ];
  }
  {
    name = "a GRUB without an EFI system partition, as grub_bios, loads no driver of the firmware";
    outcome = program_names bios_driver_invocations;
    expectation = [ "boot-signature-files" ];
  }
  {
    name =
      "a signature of the boot files needs the port of the signature, whose program signs them,"
      + " and every sealing receives the program of the starts of the menu";
    outcome =
      let
        signing_outcome =
          signature_port:
          grub_menu.outcome {
            inherit node dependencies;
            startup_signature = signature_port;
            boot_values = [
              {
                measured_programs = [
                  { sealing = "/nix/store/a-sealing/bin/endpoint-sealing"; }
                ];
              }
            ];
            settings = fill { signature.public_keys = [ "/keys/card.gpg" ]; };
          };
        signed_result = signing_outcome startup_signature;
        signed_invocations = signed_result.work.phases.signature;
        sealing_invocation = builtins.head signed_invocations;
      in
      {
        unsigned_paths = map (stated: stated.path) (signing_outcome null).errors;
        signed_result = signed_result.errors;
        starts = map baseNameOf (
          map (argument: argument.text) sealing_invocation.arguments
        );
      };
    expectation = {
      unsigned_paths = [ [ "signature" ] ];
      signed_result = [ ];
      starts = [ "boot-starts" ];
    };
  }
]
