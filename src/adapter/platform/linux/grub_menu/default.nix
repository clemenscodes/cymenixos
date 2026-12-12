{
  boot_menu,
  early_archive,
  firmware_attempt,
}:
{ cymenixos }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    dirOf
    filter
    foldl'
    genList
    hashString
    head
    length
    listToAttrs
    mapAttrs
    stringLength
    substring
    ;
  inherit (cymenixos.packages) lib;
  inherit (lib)
    concatMapStrings
    hasPrefix
    hasSuffix
    optional
    optionals
    optionalString
    removeSuffix
    unique
    ;
  inherit (cymenixos) contribution structure type;
  inherit (cymenixos) process storage;
  inherit (structure) field list_field;
  inherit (cymenixos) packages;
  archive = early_archive { inherit packages process storage; };
  appearance = import ./appearance {
    inherit packages process;
    inherit (cymenixos.appearance) palette_text;
  };
  appearance_exception = cymenixos.appearance.structures.exception.fields;
  signature = import ./signature { inherit packages process; };
  enrollment = import ./enrollment { inherit packages process; };
  load_option = import ./load_option { inherit packages; };
  measurement = import ./measurement { inherit packages load_option; };
  verification = import ./verification { inherit packages; };
  firmware_entry = import ./firmware_entry {
    inherit packages process load_option;
  };
  firmware_driver = import ./firmware_driver {
    inherit packages process load_option;
  };
  identity_error =
    mount_point:
    cymenixos.error.mismatch.type {
      path = [
        "files"
        "mount_point"
      ];
      expectation =
        "a file system of the boot files that states the identity by which GRUB"
        + " finds it";
      finding = "the file system at ${mount_point} without an identity";
    };
  placement_error =
    path: cover:
    cymenixos.error.mismatch.type {
      path = [
        "files"
        "mount_point"
      ];
      expectation = "the mount point of the file system that contains ${path}";
      finding = "another mount point, while ${path} is in the file system at ${cover}";
    };
  mount_path =
    path: if path != "/" && hasSuffix "/" path then removeSuffix "/" path else path;
  mount_cover =
    file_systems: path:
    let
      cover_presence =
        mount_point:
        mount_point != null
        && (
          mount_point == "/" || path == mount_point || hasPrefix "${mount_point}/" path
        );
      mount_points = map (
        file_system:
        let
          mount_point = file_system.mount_point or null;
        in
        if mount_point == null then null else mount_path mount_point
      ) file_systems;
      cover_points = filter cover_presence mount_points;
      deeper_point =
        deepest: point:
        if stringLength point > stringLength deepest then point else deepest;
    in
    foldl' deeper_point "/" cover_points;
  firmware_entry_error =
    flavor:
    cymenixos.error.mismatch.type {
      path = [
        "firmware_entries"
        flavor
      ];
      expectation = "a GRUB that the firmware of UEFI starts, beside an entry of the firmware";
      finding = "a GRUB without an EFI system partition";
    };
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
  signature_settings = structure "grub signature" {
    public_keys = list_field type.text;
    signer = field (type.option type.text) { default = null; };
  };
  firmware_settings = structure "grub firmware" {
    confirmed_drivers = list_field type.text;
  };
  menu_color_settings = structure "grub menu colors" {
    normal = field (type.option type.text) { default = null; };
    highlight = field (type.option type.text) { default = null; };
  };
  color_settings = structure "grub colors" {
    normal = field (type.option type.text) { default = null; };
    highlight = field (type.option type.text) { default = null; };
    menu = field menu_color_settings { default = { }; };
  };
  appearance_settings = structure "grub appearance" {
    colors = field color_settings { default = { }; };
    graphics_modes = list_field type.text;
    font = field (type.option type.text) { default = null; };
    background_image = field (type.option type.text) { default = null; };
    menu_theme = field (type.option theme) { default = null; };
    inherit (appearance_exception) theme fonts;
  };
  presence_type = type.enumeration [
    "inclusion"
    "omission"
  ];
  firmware_setup_settings = structure "grub firmware setup entry" {
    presence = field presence_type { default = "inclusion"; };
    title = field type.text { default = "Firmware setup"; };
  };
  restart_settings = structure "grub restart entry" {
    presence = field presence_type { default = "inclusion"; };
    title = field type.text { default = "Restart"; };
  };
  entry_settings = structure "grub menu entries" {
    firmware_setup = field firmware_setup_settings { default = { }; };
    restart = field restart_settings { default = { }; };
  };
  fallback_settings = structure "grub fallback" {
    depth = field type.integer { default = 9; };
  };
  menu_settings = structure "grub menu" {
    fallback = field fallback_settings { default = { }; };
    entries = field entry_settings { default = { }; };
  };
  submenu_text = entry: ''
    submenu "${entry.title}" {
      configfile ${entry.menu_path}
    }
  '';
  firmware_setup_text = title: ''
    menuentry "${title}" {
      if [ "$grub_platform" = "efi" ]; then
        fwsetup
      fi
      echo "grub: no firmware setup"
      sleep 5
    }
  '';
  restart_text = title: ''
    menuentry "${title}" --id restart {
      reboot
    }
  '';
  indented_line = line: "  ${line}\n";
  hexadecimal_digits = {
    "0" = 0;
    "1" = 1;
    "2" = 2;
    "3" = 3;
    "4" = 4;
    "5" = 5;
    "6" = 6;
    "7" = 7;
    "8" = 8;
    "9" = 9;
    a = 10;
    b = 11;
    c = 12;
    d = 13;
    e = 14;
    f = 15;
  };
  firmware_block_count = 48;
  firmware_block_start = 192;
  firmware_high_byte =
    flavor:
    let
      digest = hashString "sha256" flavor;
      digit = position: hexadecimal_digits.${substring position 1 digest};
      digest_byte = digit 0 * 16 + digit 1;
      block = digest_byte - digest_byte / firmware_block_count * firmware_block_count;
    in
    firmware_block_start + block;
  firmware_list_path = "/boot/grub/firmware-entries";
  file_reading =
    { file_systems, mount_point }:
    let
      boot_presence = file_system: file_system.mount_point == mount_point;
      boot_file_systems = filter boot_presence file_systems;
      boot_file_system = head (
        boot_file_systems
        ++ [
          {
            root = "";
            firmware_drivers = null;
          }
        ]
      );
      reading = boot_file_system.firmware_drivers != null;
    in
    {
      inherit (boot_file_system) root;
      boot_device = boot_file_system.boot_device or null;
      identity = boot_file_system.identity or null;
      declaration_presence = boot_file_systems != [ ];
      mount_plan = boot_file_system.mount_plan or "start";
      inherit reading;
      images = if reading then unique boot_file_system.firmware_drivers else [ ];
    };
  menu_path = "/boot/grub/grub.cfg";
  outcome =
    {
      node,
      settings,
      contributions,
      dependencies,
      efi_signer ? null,
      efi_certificates ? [ ],
      efi_system_directory ? null,
      efi_enrollment ? null,
      efi_loader ? null,
      firmware_setup ? false,
      confirmed_drivers ? [ ],
    }:
    let
      inherit (node) files menu;
      file_systems = contribution.values [ "file_systems" ] contributions;
      boot_reading = file_reading {
        inherit file_systems;
        inherit (files) mount_point;
      };
      placed_paths = unique [
        files.directory
        (dirOf menu_path)
      ];
      misplaced_paths = filter (
        path: mount_cover file_systems path != mount_path files.mount_point
      ) placed_paths;
      placement_errors = optionals (file_systems != [ ]) (
        map (path: placement_error path (mount_cover file_systems path)) misplaced_paths
      );
      file_root = boot_reading.root;
      driver_names = map baseNameOf boot_reading.images;
      driver_confirmation_presence = driver_names == confirmed_drivers;
      firmware_reading = boot_reading.reading && driver_confirmation_presence;
      firmware_images =
        if driver_confirmation_presence then boot_reading.images else [ ];
      mount_location = boot_menu.location files.mount_point;
      menu_location = path: file_root + mount_location path;
      early_files = contribution.values [ "early_files" ] contributions;
      measured_programs = contribution.values [ "measured_programs" ] contributions;
      measurement_program = measurement {
        inherit (files) mount_point;
        inherit menu_path efi_loader;
        firmware_flavors = attrNames firmware_entry_parts;
        inherit firmware_list_path file_system file_root;
      };
      measurement_path = "${measurement_program}/bin/boot-measurement";
      measured_step =
        program:
        process.step "measured ${baseNameOf program}" (process.invocation program [
          measurement_path
        ]) { };
      measured_steps = map measured_step measured_programs;
      measured_names = map (step: step.name) measured_steps;
      verification_part = verification {
        inherit measurement_path;
        record_directory = "${files.mount_point}${dirOf menu_path}";
        menu_file = "${files.mount_point}${menu_path}";
      };
      verification_presence = measured_programs != [ ];
      verification_start_steps = optional verification_presence (
        process.program_step "boot_verification" verification_part.start_program [ ]
          environment_predecessors
      );
      verification_check_steps = optional verification_presence (
        process.program_step "boot verification check" verification_part.check_program
          [ ]
          measured_names
      );
      firmware_entries = contribution.values [ "firmware_entries" ] contributions;
      firmware_entry_location = {
        inherit (files) mount_point;
        inherit efi_system_directory file_system file_root;
        list_path = firmware_list_path;
      };
      firmware_entry_part = flavor: {
        name = flavor;
        value = firmware_entry.entry firmware_entry_location flavor (
          firmware_high_byte flavor
        );
      };
      firmware_high_bytes = map firmware_high_byte (attrNames firmware_entry_parts);
      firmware_collision_presence =
        length (unique firmware_high_bytes) != length firmware_high_bytes;
      firmware_collision_errors = optional firmware_collision_presence (
        cymenixos.error.mismatch.type {
          path = [ "firmware_entries" ];
          expectation = "flavors whose names yield different blocks of Boot numbers";
          finding = "two flavors in one block of Boot numbers";
        }
      );
      firmware_menu =
        if firmware_entry_parts == { } then
          null
        else
          {
            entry_template = firmware_template;
            flavors = mapAttrs (flavor: _: firmware_high_byte flavor) firmware_entry_parts;
            list_path = firmware_list_path;
          };
      firmware_entry_presence = efi_system_directory != null;
      firmware_entry_parts =
        if firmware_entry_presence then
          listToAttrs (map firmware_entry_part firmware_entries)
        else
          { };
      firmware_entry_step = part: part.step;
      firmware_entry_selection = part: part.selection;
      firmware_entry_removal_steps = optional firmware_entry_presence (
        firmware_entry.removal {
          inherit efi_system_directory;
          flavors = firmware_entries;
          driver_directory_name = firmware_driver.directory_name;
          boot_mount_point = files.mount_point;
        }
      );
      drivers =
        if firmware_entry_presence then
          firmware_driver.drivers {
            inherit efi_system_directory;
            images = firmware_images;
            predecessors = signature_names;
          }
        else
          null;
      file_system = load_option.file_system {
        reading = drivers != null && firmware_reading;
        root = file_root;
      };
      driver_directory = if drivers == null then null else drivers.directory;
      driver_placement_steps =
        if drivers == null then [ ] else drivers.placement_steps;
      driver_registration_steps =
        if drivers == null then [ ] else drivers.registration_steps;
      driver_placement_names = map (step: step.name) driver_placement_steps;
      firmware_entry_steps =
        map firmware_entry_step (attrValues firmware_entry_parts)
        ++ firmware_entry_removal_steps;
      early_archive_errors =
        optional (firmware_entry_parts != { } && early_files != [ ])
          (
            cymenixos.error.mismatch.type {
              path = [ "firmware_entries" ];
              expectation =
                "a firmware start without early files, since the firmware hands its kernel the"
                + " initramfs alone and never the archive of early files";
              finding = "a firmware start beside early files";
            }
          );
      database_errors =
        optional (efi_enrollment != null && efi_enrollment.certificates == [ ])
          (
            cymenixos.error.mismatch.type {
              path = [ "enrollment" ];
              expectation = "a db with the certificate that signs the start";
              finding = "a db without a certificate, which would refuse every start";
            }
          );
      firmware_entry_errors =
        if firmware_entry_presence then
          [ ]
        else
          map firmware_entry_error firmware_entries;
      archive_part = archive {
        inherit early_files menu_location;
        boot_directory = files.directory;
      };
      default_flavor = dependencies.flavors.settings.default_flavor;
      theme_concern = cymenixos.concern {
        port = cymenixos.ports.flavors.appearance.theme;
        interface = dependencies.themes.${default_flavor} or null;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      font_concern = cymenixos.concern {
        port = cymenixos.ports.flavors.appearance.fonts.monospace;
        interface = dependencies.fonts.monospace.${default_flavor} or null;
        exception = settings.appearance.fonts.monospace;
        path = [
          "appearance"
          "fonts"
          "monospace"
        ];
      };
      look = appearance {
        inherit menu_location;
        settings = settings.appearance;
        theme = theme_concern.value;
        font = font_concern.value;
        boot_directory = files.directory;
      };
      inherit (settings.menu) entries fallback;
      firmware_setup_presence =
        firmware_setup && entries.firmware_setup.presence == "inclusion";
      restart_presence = entries.restart.presence == "inclusion";
      firmware_setup_count = if firmware_setup_presence then 1 else 0;
      restart_count = if restart_presence then 1 else 0;
      restart_index = length settings.submenus + firmware_setup_count;
      leading_count = restart_index + restart_count;
      later_indices = genList (
        index: toString (leading_count + index + 1)
      ) fallback.depth;
      fallback_indices =
        later_indices ++ optional restart_presence (toString restart_index);
      next_fallback = concatStringsSep " " (
        [ (toString leading_count) ] ++ fallback_indices
      );
      fallback_line = optionalString (fallback_indices != [ ]) ''
        set fallback="${concatStringsSep " " fallback_indices}"
      '';
      default_line = optionalString (leading_count != 0) ''
        set default=${toString leading_count}
      '';
      entry_commands = concatMapStrings indented_line settings.entry_commands;
      inherit (archive_part) menu_archive;
      refusal_line = "  linux ${menu_location "${files.directory}/refused"}";
      guarded_initrd = images: [
        "if ! initrd ${images}; then"
        refusal_line
        "fi"
      ];
      initrd_lines =
        if early_files == [ ] then
          guarded_initrd "${file_root}@initramfs@"
        else
          [ "if [ -f ${menu_archive} ]; then" ]
          ++ map (line: "  " + line) (
            guarded_initrd "${file_root}@initramfs@ ${menu_archive}"
          )
          ++ [ "else" ]
          ++ map (line: "  " + line) (guarded_initrd "${file_root}@initramfs@")
          ++ [ "fi" ];
      initrd_text = concatMapStrings indented_line initrd_lines;
      start_text = ''
          set gfxpayload=keep
        ${entry_commands}  linux ${file_root}@kernel@ @parameters@
        ${initrd_text}'';
      firmware_template = ''
        menuentry "@title@" --id @identifier@ {
          bootnext @boot_number@
        ${start_text}}
      '';
      signature_part = signature {
        settings = settings.signature or null;
        boot_directory = files.directory;
        menu_directory = dirOf menu_path;
        inherit efi_signer efi_certificates efi_system_directory;
        efi_driver_directory = driver_directory;
        predecessors = [ "activation" ] ++ measured_names ++ driver_placement_names;
      };
      signature_names = map (step: step.name) signature_part.steps;
      link_program = packages.writeShellApplication {
        name = "boot-link";
        runtimeInputs = [ packages.coreutils ];
        text = ''
          mount_point="$1"
          if [ "$(stat --file-system --format %T "$mount_point")" = msdos ]; then
            echo "boot-link: $mount_point is FAT, which knows no link"
            exit 0
          fi
          ln --symbolic --no-dereference --force . "$mount_point/boot"
        '';
      };
      link_steps = optional (files.mount_point != "/") (
        process.program_step "boot_link" "${link_program}/bin/boot-link"
          [
            files.mount_point
          ]
          [ "activation" ]
      );
      signature_presence = (settings.signature or null) != null;
      transition_archive_steps =
        if signature_presence then [ ] else archive_part.steps;
      transition_look_steps = if signature_presence then [ ] else look.steps;
      transition_steps =
        transition_look_steps ++ transition_archive_steps ++ link_steps;
      boot_steps = look.steps ++ archive_part.steps ++ link_steps;
      enrollment_steps =
        if efi_enrollment == null then
          [ ]
        else
          (enrollment {
            inherit (efi_enrollment)
              certificates
              digests
              exchange_keys
              platform_key
              ;
            inherit efi_loader;
            predecessors = [ "activation" ] ++ signature_names;
          }).steps;
      signature_steps =
        measured_steps
        ++ driver_placement_steps
        ++ signature_part.steps
        ++ enrollment_steps
        ++ firmware_entry_steps
        ++ driver_registration_steps
        ++ verification_check_steps;
      hierarchy_contribution = contribution cymenixos.ports.flavors.base.hierarchy {
        steps = {
          transition = transition_steps;
          boot = boot_steps;
          signature = signature_steps;
          start = [ environment_step ] ++ attempt_steps ++ verification_start_steps;
        };
      };
      environment_presence_on_system = efi_system_directory != null;
      environment_path =
        if environment_presence_on_system then
          "${efi_system_directory}/EFI/cymenixos/grubenv"
        else
          "${dirOf menu_path}/grubenv";
      environment_location =
        if environment_presence_on_system then
          "($loader_device)/EFI/cymenixos/grubenv"
        else
          menu_location environment_path;
      environment_header = "# GRUB Environment Block\nnext_entry=\n";
      environment_filler = genList (_: "#") (1024 - stringLength environment_header);
      empty_environment = packages.writeText "grubenv" (
        environment_header + concatStringsSep "" environment_filler
      );
      environment_predecessors =
        if environment_presence_on_system then
          [ (storage.mount_step_name efi_system_directory) ]
        else if files.mount_point == "/" || boot_reading.mount_plan == "initramfs" then
          [ "activation" ]
        else
          [ (storage.mount_step_name files.mount_point) ];
      environment_program = packages.writeShellApplication {
        name = "boot-environment";
        runtimeInputs = [ packages.coreutils ];
        text = ''
          if [ -d "${dirOf (dirOf environment_path)}" ]; then
            mkdir --parents "${dirOf environment_path}"
            cp ${empty_environment} "${environment_path}"
          fi
        '';
      };
      attempt_program = packages.writeShellApplication {
        name = "firmware-attempt";
        runtimeInputs = [
          packages.coreutils
          packages.e2fsprogs
        ];
        text = ''
          attempt_file="${firmware_attempt.file}"
          if [ ! -e "$attempt_file" ]; then
            exit 0
          fi
          chattr -i "$attempt_file"
          rm "$attempt_file"
          echo "firmware-attempt: ${firmware_attempt.name} removed"
        '';
      };
      attempt_steps = optional (firmware_entry_parts != { }) (
        process.program_step "firmware_attempt"
          "${attempt_program}/bin/firmware-attempt"
          [ ]
          [ "firmware_variables" ]
      );
      environment_step =
        process.program_step "boot_environment"
          "${environment_program}/bin/boot-environment"
          [ ]
          environment_predecessors;
    in
    {
      errors =
        theme_concern.errors
        ++ font_concern.errors
        ++ placement_errors
        ++ firmware_entry_errors
        ++ firmware_collision_errors
        ++ early_archive_errors
        ++ database_errors;
      menu_search_path = menu_location menu_path;
      menu_search_hint = boot_reading.boot_device;
      menu_search_identity = boot_reading.identity;
      menu_search_errors = optional (
        boot_reading.declaration_presence && boot_reading.identity == null
      ) (identity_error files.mount_point);
      interface = {
        menu = {
          path = menu_path;
          header =
            "set timeout=${toString menu.timeout}\n"
            + fallback_line
            + default_line
            + look.text
            + concatMapStrings submenu_text settings.submenus
            + optionalString firmware_setup_presence (
              firmware_setup_text entries.firmware_setup.title
            )
            + optionalString restart_presence (restart_text entries.restart.title);
          entry_template = ''
            menuentry "@title@" --id @identifier@ {
            ${start_text}}
          '';
          group_template = ''
            submenu "@title@" --id @identifier@ {
            @entries@}
          '';
          selection_template = ''
            set default="@default@"
            load_env --file ${environment_location} --skip-sig next_entry
            if [ -n "''${next_entry}" ]; then
              set default="''${next_entry}"
              set fallback="${next_fallback}"
              set next_entry=
              save_env --file ${environment_location} next_entry
            fi
          '';
          environment = {
            path = environment_path;
            template = "# GRUB Environment Block\nnext_entry=@entry@\n";
            size = 1024;
            filler = "#";
          };
          firmware = firmware_menu;
        };
        files = files // {
          growths = contribution.values [ "growths" ] contributions;
        };
        efi_signature = signature_part.file_program;
        firmware_selections = mapAttrs (
          _: firmware_entry_selection
        ) firmware_entry_parts;
        formats = [
          "ext4"
          "btrfs"
          "vfat"
          "squashfs"
          "zfs"
        ];
        pool_compatibilities.zfs = "grub";
        early_archive =
          if archive_part.writer == null then
            null
          else
            { inherit (archive_part) writer path; };
      };
      contributions = [ hierarchy_contribution ];
    };
in
{
  settings_fields = {
    submenus = list_field submenu;
    menu = field menu_settings { default = { }; };
    appearance = field appearance_settings { default = { }; };
    entry_commands = list_field type.text;
    signature = field (type.option signature_settings) { default = null; };
  };
  inherit firmware_settings;
  inherit outcome file_reading;
}
