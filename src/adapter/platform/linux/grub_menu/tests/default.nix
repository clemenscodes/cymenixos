{ cymenixos, platform }:
let
  inherit (builtins) attrNames match;
  inherit (cymenixos) filling structure;
  grub_menu = platform.grub_menu { inherit cymenixos; };
  settings_structure = structure "grub menu" grub_menu.settings_fields;
  fill =
    value:
    filling {
      type = settings_structure;
      inherit value;
    };
  node = {
    files = {
      directory = "/boot/cymenixos";
      mount_point = "/boot/";
    };
    menu.timeout = 3;
  };
  dependencies = {
    flavors.settings.default_flavor = "desktop";
    themes = { };
    fonts.monospace = { };
  };
  outcome =
    value: contributions:
    grub_menu.outcome {
      inherit node contributions dependencies;
      settings = fill value;
    };
  plain_outcome = outcome { } [ ];
  inherit (plain_outcome.interface) menu;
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
      contributions = [ ];
      settings = fill value;
      firmware_setup = true;
    }).interface.menu.header;
  early_file = {
    path = "/etc/secret.key";
    source = "/secret.key";
  };
  early_outcome = outcome { } [ { early_files = [ early_file ]; } ];
  signed_outcome = outcome {
    signature.public_keys = [ "/keys/card.gpg" ];
  } [ { early_files = [ early_file ]; } ];
  signed_steps = (builtins.head signed_outcome.contributions).value.steps;
  step_names = steps: map (step: step.name) steps;
  entry_contributions = [ { firmware_entries = [ "eac" ]; } ];
  efi_entry_outcome = grub_menu.outcome {
    inherit node dependencies;
    contributions = entry_contributions;
    settings = fill { };
    efi_system_directory = "/efi";
  };
  efi_entry_steps = (builtins.head efi_entry_outcome.contributions).value.steps;
  bare_entry_outcome = outcome { } entry_contributions;
  early_entry_outcome = grub_menu.outcome {
    inherit node dependencies;
    contributions = entry_contributions ++ [ { early_files = [ early_file ]; } ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  firmware_menu = efi_entry_outcome.interface.menu.firmware;
  entryless_outcome = grub_menu.outcome {
    inherit node dependencies;
    contributions = [ ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  entryless_steps = (builtins.head entryless_outcome.contributions).value.steps;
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
  driver_contributions = [ { file_systems = driver_file_systems; } ];
  driver_outcome = grub_menu.outcome {
    inherit node dependencies;
    contributions = driver_contributions;
    settings = fill { signature.public_keys = [ "/keys/card.gpg" ]; };
    confirmed_drivers = [
      "volume_driver_x64.efi"
      "ext2_x64.efi"
    ];
    efi_system_directory = "/efi";
  };
  driver_steps =
    (builtins.head driver_outcome.contributions).value.steps.signature;
  unconfirmed_outcome =
    confirmed_drivers:
    grub_menu.outcome {
      inherit node dependencies;
      contributions = driver_contributions;
      settings = fill { signature.public_keys = [ "/keys/card.gpg" ]; };
      inherit confirmed_drivers;
      efi_system_directory = "/efi";
    };
  unconfirmed_steps =
    confirmed_drivers:
    step_names (builtins.head (unconfirmed_outcome confirmed_drivers).contributions)
      .value.steps.signature;
  named_step =
    steps: name: builtins.head (builtins.filter (step: step.name == name) steps);
  load_option = import ../load_option { inherit (cymenixos) packages; };
  firmware_driver = import ../firmware_driver {
    inherit (cymenixos) packages process;
    inherit load_option;
  };
  driverless_part = firmware_driver.drivers {
    efi_system_directory = "/efi";
    images = [ ];
    predecessors = [ ];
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
  dataset_template = dataset_outcome.interface.menu.entry_template;
  dataset_outcome = grub_menu.outcome {
    inherit node dependencies;
    contributions = [ { file_systems = dataset_file_systems; } ];
    settings = fill { };
    efi_system_directory = "/efi";
  };
  bios_driver_outcome = outcome {
    signature.public_keys = [ "/keys/card.gpg" ];
  } driver_contributions;
  bios_driver_steps =
    (builtins.head bios_driver_outcome.contributions).value.steps.signature;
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
    contributions = [ { file_systems = identified_file_systems; } ];
    settings = fill { };
  };
  root_files_outcome = grub_menu.outcome {
    inherit dependencies;
    node = node // {
      files = node.files // {
        mount_point = "/";
      };
    };
    contributions = [ { file_systems = driver_file_systems; } ];
    settings = fill { };
  };
in
[
  {
    name =
      "boot files whose mount point is not the file system that contains them are refused,"
      + " since the menu and the steps of the boot files would name the wrong file system";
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
            mount_plan = "initramfs";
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
      "a set of drivers the owner never confirmed on this firmware is neither placed nor "
      + "registered, and the registration removes every driver of earlier generations";
    outcome = map unconfirmed_steps [
      [ ]
      [ "ext2_x64.efi" ]
      [
        "ext2_x64.efi"
        "volume_driver_x64.efi"
      ]
    ];
    expectation = [
      [
        "boot_signature"
        "firmware entry removal"
        "firmware driver registration"
      ]
      [
        "boot_signature"
        "firmware entry removal"
        "firmware driver registration"
      ]
      [
        "boot_signature"
        "firmware entry removal"
        "firmware driver registration"
      ]
    ];
  }
  {
    name =
      "with a signature only the boot packs the archive of the early files, "
      + "which the plan signature then signs, and an activation leaves it as it is";
    outcome = {
      transition = step_names signed_steps.transition;
      boot = step_names signed_steps.boot;
      signature = step_names signed_steps.signature;
    };
    expectation = {
      transition = [ "boot_link" ];
      boot = [
        "early_archive"
        "boot_link"
      ];
      signature = [ "boot_signature" ];
    };
  }
  {
    name =
      "the menu of GRUB states its submenus, its menu, its appearance, its entry commands "
      + "and its signature";
    outcome = attrNames grub_menu.settings_fields;
    expectation = [
      "appearance"
      "entry_commands"
      "menu"
      "signature"
      "submenus"
    ];
  }
  {
    name = "GRUB reads the boot files from a pool of ZFS only of the compatibility grub";
    outcome = plain_outcome.interface.pool_compatibilities;
    expectation.zfs = "grub";
  }
  {
    name = "the menu lives at the path of GRUB and the boot files keep their node and growths";
    outcome = {
      inherit (menu) path;
      inherit (plain_outcome.interface) files;
    };
    expectation = {
      path = "/boot/grub/grub.cfg";
      files = node.files // {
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
      "the menu falls back through nine later entries and keeps the firmware setup and"
      + " Restart by default";
    outcome = (fill { }).menu;
    expectation = {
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
  }
  {
    name = "a declared depth of the fallback reaches the header";
    outcome = (outcome { menu.fallback.depth = 2; } [ ]).interface.menu.header;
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
        firmware_setup.presence = "omission";
        restart.presence = "omission";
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
          entries.restart.presence = "omission";
        };
      } [ ]).interface.menu.header;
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
    name = "a presence beside inclusion and omission is a type mismatch";
    outcome = map (entry: entry.variant) (
      cymenixos.type.errors {
        type = settings_structure;
        value.menu.entries.restart.presence = "hidden";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a submenu loads its menu and the first entry after the submenus is the default";
    outcome = submenu_outcome.interface.menu.header;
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
      "the selection keeps the fallback of the header and, for the entry that cymenixos next"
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
      + "contributes only the link of boot";
    outcome =
      map (step: step.name)
        (builtins.head plain_outcome.contributions).value.steps.boot;
    expectation = [ "boot_link" ];
  }
  {
    name = "an entry with early files loads their archive where it exists";
    outcome = presence (
      ".*if \\[ -f /cymenixos/early_files/initramfs.cpio ];.*"
      + "initrd @initramfs@ /cymenixos/early_files/initramfs.cpio.*"
    ) early_outcome.interface.menu.entry_template;
    expectation = true;
  }
  {
    name = "early files contribute the steps of their archive to the hierarchy";
    outcome = map (record: record.receiver.key) early_outcome.contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "the interface states the writer of the archive only where early files exist";
    outcome = {
      plain = plain_outcome.interface.early_archive;
      early = early_outcome.interface.early_archive.writer != null;
    };
    expectation = {
      plain = null;
      early = true;
    };
  }
  {
    name = "a GRUB of UEFI places the entry of a flavor in the firmware and offers its selection";
    outcome = {
      signature = step_names efi_entry_steps.signature;
      inherit (efi_entry_outcome) errors;
      selection = presence selection_pattern efi_entry_outcome.interface.firmware_selections.eac;
    };
    expectation = {
      signature = [
        "firmware entry eac"
        "firmware entry removal"
        "firmware driver registration"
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
      + " checks the prediction of the next default start after the sealing";
    outcome =
      let
        sealed_outcome = grub_menu.outcome {
          inherit node dependencies;
          contributions = [
            {
              firmware_entries = [ "eac" ];
              measured_programs = [ "/nix/store/a-sealing/bin/endpoint-sealing" ];
            }
          ];
          settings = fill { };
          efi_system_directory = "/efi";
        };
        sealed_steps = (builtins.head sealed_outcome.contributions).value.steps;
        step_summary = step: {
          inherit (step) name predecessors;
        };
        check_steps = builtins.filter (
          step: step.name == "boot verification check"
        ) sealed_steps.signature;
      in
      {
        start = map (step: step.name) sealed_steps.start;
        check = map step_summary check_steps;
        unsealed = map (step: step.name) efi_entry_steps.start;
      };
    expectation = {
      start = [
        "boot_environment"
        "firmware_attempt"
        "boot_verification"
      ];
      check = [
        {
          name = "boot verification check";
          predecessors = [ "measured endpoint-sealing" ];
        }
      ];
      unsealed = [
        "boot_environment"
        "firmware_attempt"
      ];
    };
  }
  {
    name =
      "a start of a machine with a firmware flavor removes the attempt of bootnext once efivarfs is"
      + " mounted, so GRUB starts the entry of the firmware again at the next start";
    outcome = map (step: {
      inherit (step) name predecessors;
    }) (builtins.head efi_entry_outcome.contributions).value.steps.start;
    expectation = [
      {
        name = "boot_environment";
        predecessors = [ "mount /efi" ];
      }
      {
        name = "firmware_attempt";
        predecessors = [ "firmware_variables" ];
      }
    ];
  }
  {
    name =
      "an entry of a firmware flavor starts its generation through GRUB where bootnext finds no"
      + " entry or the firmware refuses BootNext";
    outcome = firmware_menu.entry_template;
    expectation = ''
      menuentry "@title@" --id @identifier@ {
        bootnext @boot_number@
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
      "boot files that the initramfs mounts, as a dataset of zfs, need no mount of the start before"
      + " the environment of GRUB";
    outcome =
      (grub_menu.file_reading {
        file_systems = [
          {
            mount_point = "/boot";
            root = "/boot@";
            mount_plan = "initramfs";
            firmware_drivers = [ ];
          }
        ];
        mount_point = "/boot";
      }).mount_plan;
    expectation = "initramfs";
  }
  {
    name = "a GRUB without a flavor of the firmware states no firmware in its menu";
    outcome = entryless_outcome.interface.menu.firmware;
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
    outcome = step_names entryless_steps.signature;
    expectation = [
      "firmware entry removal"
      "firmware driver registration"
    ];
  }
  {
    name =
      "a GRUB of UEFI places the drivers of its boot files before the signature, which signs "
      + "them with GRUB, and registers them in the firmware after it";
    outcome = {
      steps = step_names driver_steps;
      signature = (named_step driver_steps "boot_signature").predecessors;
      registration =
        (named_step driver_steps "firmware driver registration").predecessors;
    };
    expectation = {
      steps = [
        "firmware driver placement"
        "boot_signature"
        "firmware entry removal"
        "firmware driver registration"
      ];
      signature = [
        "activation"
        "firmware driver placement"
      ];
      registration = [
        "activation"
        "firmware driver placement"
        "boot_signature"
      ];
    };
  }
  {
    name =
      "the firmware loads the drivers of the file system of the boot files alone, each once, "
      + "the volume driver before the driver of the file system, and reads the boot files";
    outcome = boot_reading driver_file_systems;
    expectation = {
      root = "";
      mount_plan = "start";
      reading = true;
      boot_device = null;
      identity = null;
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
      mount_plan = "start";
      reading = true;
      boot_device = null;
      identity = null;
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
        mount_plan = "start";
        reading = false;
        boot_device = null;
        identity = null;
        declaration_presence = true;
        images = [ ];
      }
      {
        root = "";
        mount_plan = "start";
        reading = false;
        boot_device = null;
        identity = null;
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
      "a machine without drivers places nothing and its registration "
      + "removes every driver of earlier generations";
    outcome = {
      placement = step_names driverless_part.placement_steps;
      registration = step_names driverless_part.registration_steps;
    };
    expectation = {
      placement = [ ];
      registration = [ "firmware driver registration" ];
    };
  }
  {
    name =
      "the start empties the environment block through boot-environment, which writes it only "
      + "where the menu exists, so a system without boot files, as the one in memory, starts";
    outcome =
      let
        start_steps = (builtins.head plain_outcome.contributions).value.steps.start;
        environment_step = named_step start_steps "boot_environment";
      in
      {
        program = baseNameOf environment_step.invocation.program;
        inherit (environment_step) predecessors;
      };
    expectation = {
      program = "boot-environment";
      predecessors = [ "mount /boot/" ];
    };
  }
  {
    name = "a GRUB without an EFI system partition, as grub_bios, loads no driver of the firmware";
    outcome = step_names bios_driver_steps;
    expectation = [ "boot_signature" ];
  }
]
