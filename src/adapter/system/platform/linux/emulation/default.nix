{
  busybox,
  canokey-qemu,
  callPackage,
  closureInfo,
  coreutils,
  core,
  dbus,
  e2fsprogs,
  efibootmgr,
  elogind,
  erofs-utils,
  gawk,
  gnugrep,
  grub2,
  kmod,
  lib,
  linkFarm,
  lvm2,
  nix,
  OVMF,
  openssh,
  procps,
  qemu_kvm,
  shadow,
  socat,
  stdenvNoCC,
  swtpm,
  util-linux,
  writeShellApplication,
  writeText,
  xorriso,
  disk_image,
  cymenixos_program,
  machine_value,
  realization_offers,
  channels,
  paths,
}:
let
  inherit (builtins)
    any
    baseNameOf
    concatStringsSep
    elem
    filter
    genList
    hashString
    head
    length
    toJSON
    ;
  inherit (lib)
    concatMapStrings
    concatMapStringsSep
    escapeShellArg
    getExe
    imap0
    imap1
    optional
    optionalString
    removeSuffix
    splitString
    take
    unique
    ;
  payload_menu = writeText "payload.cfg" ''
    serial --unit=0 --speed=115200
    terminal_input serial
    terminal_output serial
    set serial_terminal=present
    export serial_terminal
    insmod part_gpt
    insmod lvm
    insmod ext2
    insmod btrfs
    if search --no-floppy --set=root --file /grub/grub.cfg; then
      configfile /grub/grub.cfg
    else
      search --no-floppy --set=root --file /boot/grub/grub.cfg
      configfile /boot/grub/grub.cfg
    fi
  '';
  payload = stdenvNoCC.mkDerivation {
    name = "payload.iso";
    dontUnpack = true;
    nativeBuildInputs = [
      grub2
      xorriso
    ];
    buildPhase = ''
      mkdir --parents iso/payload
      cp ${payload_menu} iso/payload/grub.cfg
      cp --recursive ${grub2}/lib/grub/i386-pc iso/payload/i386-pc
      grub-mkimage --format i386-pc-eltorito --prefix /payload \
        --output iso/payload/eltorito.img biosdisk iso9660
      xorriso -as mkisofs -R -b payload/eltorito.img -no-emul-boot \
        -boot-load-size 4 -boot-info-table -o payload.iso iso
    '';
    installPhase = ''
      cp payload.iso "$out"
    '';
  };
  boot_bound_milliseconds = 20000;
  default_probe_bound_seconds = 60;
  serial_search = "grep --quiet --text --extended-regexp";
  store_tag = "store";
  store_share = {
    adapter = "erofs";
    mount_point = "/nix/store";
    tag = store_tag;
  };
  gate_closure_room = {
    copies = 2;
    addition = 8589934592;
  };
  window_closure_room = disk_image.image_closure_room;
  storage_reserve_bytes = 2147483648;
  storage_prefixes = [
    [
      "system"
      "storage"
      "pools"
    ]
    [
      "system"
      "storage"
      "disks"
    ]
    [
      "system"
      "storage"
      "unlocking"
    ]
    [
      "system"
      "hardware"
      "disks"
    ]
  ];
  storage_entry_presence =
    entry:
    let
      prefix_presence = prefix: take (length prefix) entry.path == prefix;
    in
    entry.path == [
      "system"
      "storage"
    ]
    || any prefix_presence storage_prefixes;
  storage_record = entry: {
    inherit (entry) path adapter_name digest;
  };
  storage_fingerprint =
    manifest:
    let
      storage_entries = filter storage_entry_presence manifest;
      storage_records = map storage_record storage_entries;
    in
    hashString "sha256" (toJSON storage_records);
  inherit (core) process;
  busybox_invocation =
    arguments: process.invocation "${busybox}/bin/busybox" arguments;
  report_script = ''
    report="$1"
    attempt=1
    until printf '%s\n' "$report" > /dev/console; do
      if [ "$attempt" -ge ${toString report_attempts} ]; then
        echo "error: console-report: console refused '$report'" >&2
        exit 1
      fi
      attempt=$((attempt + 1))
      sleep 0.05
    done
  '';
  console_report = writeShellApplication {
    name = "console-report";
    runtimeInputs = [ coreutils ];
    text = report_script;
  };
  report_attempts = 40;
  report_program = "${console_report}/bin/console-report";
  report_invocation = text: process.invocation report_program [ text ];
  rest_invocation = busybox_invocation [
    "sleep"
    "2147483647"
  ];
  power_off_invocation = process.invocation "/usr/bin/poweroff" [ ];
  retry = {
    interval.milliseconds = 250;
    time_bound.milliseconds = 300000;
  };
  probe_retry_bound = retry.time_bound.milliseconds;
  retried_invocation = invocation: invocation // { inherit retry; };
  probe_step_program = writeShellApplication {
    name = "probe-step";
    runtimeInputs = [ coreutils ];
    text = ''
      ledger="$1"
      interval="$2"
      bound="$3"
      expectation="$4"
      shift 4
      deadline=$(($(date +%s%3N) + bound))
      status=0
      output=$("$@" 2>&1) || status=$?
      until [ "$status" = 0 ]; do
        if [ "$(date +%s%3N)" -ge "$deadline" ]; then
          if [ -n "$output" ]; then
            ${report_program} "$output"
          fi
          ${report_program} "error: probe: $expectation failed (status $status)"
          echo "$expectation" >> "$ledger"
          exit 0
        fi
        sleep "$(printf '%d.%03d' $((interval / 1000)) $((interval % 1000)))"
        status=0
        output=$("$@" 2>&1) || status=$?
      done
      uptime=$(cut --delimiter " " --fields 1 /proc/uptime)
      ${report_program} "probe: $expectation ($(printf '%.1f' "$uptime")s)"
    '';
  };
  probe_summary_program = writeShellApplication {
    name = "probe-summary";
    runtimeInputs = [ coreutils ];
    text = ''
      ledger="$1"
      success_report="$2"
      failures=0
      if [ -e "$ledger" ]; then
        failures=$(wc --lines < "$ledger")
      fi
      if [ "$failures" != 0 ]; then
        ${report_program} "error: probe: $failures probes failed"
      else
        ${report_program} "$success_report"
      fi
      touch "$ledger.done"
    '';
  };
  argument_text = argument: argument.text;
  probe_step =
    {
      ledger,
      invocation,
      expectation,
      retry_bound ? probe_retry_bound,
    }:
    process.invocation "${probe_step_program}/bin/probe-step" (
      [
        ledger
        (toString retry.interval.milliseconds)
        (toString retry_bound)
        expectation
        invocation.program
      ]
      ++ map argument_text invocation.arguments
    )
    // {
      environment = invocation.environment or { };
    };
  probe_summary =
    ledger:
    process.invocation "${probe_summary_program}/bin/probe-summary" [
      ledger
      (probe_success_report ledger)
    ];
  ledger_subject = ledger: removeSuffix "-probe-failures" (baseNameOf ledger);
  probe_success_report =
    ledger: "probe: every probe of ${ledger_subject ledger} passed";
  probe_completion =
    ledger:
    process.invocation "${coreutils}/bin/test" [
      "-e"
      "${ledger}.done"
    ];
  account_process_probe =
    account: program:
    process.invocation "${procps}/bin/pgrep" [
      "--quiet"
      "--uid"
      account
      "--exact"
      program
    ];
  login_service_program = writeShellApplication {
    name = "login-service-wait";
    runtimeInputs = [
      coreutils
      dbus
      gnugrep
    ];
    text = ''
      if [ ! -S /run/dbus/system_bus_socket ]; then
        exit 1
      fi
      owner=$(dbus-send --system --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.NameHasOwner string:org.freedesktop.login1)
      grep --quiet "boolean true" <<< "$owner"
    '';
  };
  login_service_wait = retried_invocation (
    process.invocation "${login_service_program}/bin/login-service-wait" [ ]
  );
  login_probe = process.invocation "${elogind}/bin/loginctl" [
    "--no-pager"
    "list-sessions"
  ];
  automatic_login =
    account: terminal:
    process.invocation "${util-linux}/bin/agetty" [
      "--autologin"
      account
      "--noclear"
      "--login-program"
      "${shadow}/bin/login"
      terminal
      "linux"
    ];
  login_program = account: terminal: {
    adapter = "shell";
    output = "console";
    invocations = [
      login_service_wait
      login_probe
    ];
    handoff = automatic_login account terminal;
    rescue = rest_invocation;
  };
  partition_query = "${util-linux}/bin/partx --show";
  partition_selection = "--noheadings --nr 1 disk.raw";
  table_probe = "${util-linux}/bin/blkid --probe --match-tag PTTYPE --output value disk.raw";
  root_extent = ''skip="$((root_start * 512))" count="$((root_sectors * 512))"'';
  session_output_commands = report_tag: session_log: ''
    if ! partition_table=$(${table_probe}); then
      echo "error: ${report_tag}: disk.raw not probed" >&2
      exit 1
    fi
    if [ -n "$partition_table" ]; then
      root_start=$(${partition_query} --output START ${partition_selection})
      root_sectors=$(${partition_query} --output SECTORS ${partition_selection})
      dd if=disk.raw of=root.raw bs=1M iflag=skip_bytes,count_bytes ${root_extent} \
        conv=sparse status=none
    else
      cp disk.raw root.raw
    fi
    if ! ${e2fsprogs}/bin/e2fsck -fy root.raw; then
      echo "${report_tag}: journal of root replayed"
    fi
    echo "${report_tag}: ${session_log}:"
    ${e2fsprogs}/bin/debugfs -R "cat ${session_log}" root.raw | tail --lines 60
  '';
  blank_file = blank_disk: "${blank_disk.role}.raw";
  error_text =
    errors:
    let
      error_descriptions = map core.error.description errors;
    in
    concatStringsSep "\n" error_descriptions;
  machine_outcome =
    machine:
    if machine.errors != [ ] then
      throw (error_text machine.errors)
    else
      machine.outcome;
  disk_setup =
    {
      machine,
      board,
      disk_bus,
      disk_size,
      store_supply,
      disk_passphrase,
      root_preparation,
      closure_roots,
      closure_room,
      report_tag,
      blank_disks ? [ ],
      disk_boot ? false,
    }:
    let
      disks =
        machine.outcome.interfaces."system.storage.disks"
          or (throw "an image of the disks needs a machine that states system.storage.disks");
      drive_options = {
        fixed_disk = "format=raw,cache=unsafe";
        optical_disc = "format=raw,media=cdrom,readonly=on";
      };
      controller_bus_names = {
        pc = "ahci";
        q35 = "ide";
      };
      controller_bus_name = controller_bus_names.${board};
      controller_buses = {
        pc = "ahci.0";
        q35 = "ide.0";
      };
      device_names = {
        virtio = "virtio-blk-pci";
        ahci = "ide-hd,bus=${controller_buses.${board}}";
        usb = "usb-storage,bus=xhci.0";
      };
      medium_devices = {
        fixed_disk = device_names.${disk_bus};
        optical_disc = "ide-cd";
      };
      ahci_controllers = {
        pc = "-device ahci,id=ahci";
        q35 = "";
      };
      controller_arguments = {
        virtio = "";
        ahci = ahci_controllers.${board};
        usb = "-device qemu-xhci,id=xhci";
        nvme = "";
      };
      blank_controller = blank_disk: blank_disk.controller or disk_bus;
      blank_controllers = unique (map blank_controller blank_disks);
      foreign_controllers = filter (
        controller: controller != disk_bus
      ) blank_controllers;
      blank_controller_arguments = map (
        controller: controller_arguments.${controller}
      ) foreign_controllers;
      boot_order = index: optionalString disk_boot ",bootindex=${toString index}";
      ordered_drive_arguments =
        index: disk:
        let
          options = drive_options.${disk.medium};
          drive = "file=${disk.file},if=none,${options},id=${disk.role}";
          device_name = medium_devices.${disk.medium};
          identity = "drive=${disk.role},serial=${disk.serial}";
          device = "${device_name},${identity}${boot_order index}";
        in
        "-drive ${drive} -device ${device}";
      blank_device_names = device_names // {
        nvme = "nvme";
      };
      ahci_presence = blank_disk: blank_controller blank_disk == "ahci";
      machine_ahci_count = if disk_bus == "ahci" then length disks.disks else 0;
      ahci_roles = map (blank_disk: blank_disk.role) (
        filter ahci_presence blank_disks
      );
      ahci_port =
        role:
        let
          role_positions = imap0 (position: stated_role: {
            inherit position;
            role = stated_role;
          }) ahci_roles;
          matching = filter (stated: stated.role == role) role_positions;
        in
        machine_ahci_count + (head matching).position;
      blank_device_name =
        blank_disk:
        if ahci_presence blank_disk then
          "ide-hd,bus=${controller_bus_name}.${toString (ahci_port blank_disk.role)}"
        else
          blank_device_names.${blank_controller blank_disk};
      blank_drive_arguments =
        blank_disk:
        let
          inherit (blank_disk) role serial;
          device_name = blank_device_name blank_disk;
          sector_size = toString (blank_disk.sector_size or 512);
          file = blank_file blank_disk;
          drive = "file=${file},if=none,${drive_options.fixed_disk},id=${role}";
          sectors = "logical_block_size=${sector_size},physical_block_size=${sector_size}";
          slot = optionalString (blank_disk ? slot) ",addr=${blank_disk.slot}";
          boot_index = optionalString (
            blank_disk ? boot_index
          ) ",bootindex=${toString blank_disk.boot_index}";
          publication = "${slot}${boot_index}";
          device = "${device_name},drive=${role},serial=${serial},${sectors}${publication}";
        in
        "-drive ${drive} -device ${device}";
      writing = disk_image.writing {
        inherit
          machine
          disk_size
          store_supply
          disk_passphrase
          root_preparation
          closure_roots
          closure_room
          report_tag
          ;
      };
      store_image_commands = ''
        sed 's|^/nix/store/||' ${writing.store_closure}/store-paths > store-names
        mkdir --parents link_tree/.links
        tar --create --owner 0 --group 0 --numeric-owner --sort name --mtime @0 \
          --directory /nix/store --files-from store-names \
          --directory "$PWD/link_tree" .links |
          mkfs.erofs --quiet -zlz4 -L ${store_tag} -T 0 \
            -U 00000000-0000-0000-0000-000000000000 --tar=f store.erofs
      '';
      store_image = stdenvNoCC.mkDerivation {
        name = "${report_tag}-store";
        dontUnpack = true;
        nativeBuildInputs = [ erofs-utils ];
        buildPhase = store_image_commands;
        installPhase = ''
          install -D --mode 0444 store.erofs "$out/store.erofs"
        '';
      };
      store_drive =
        file:
        concatStringsSep "," [
          "file=${file}"
          "if=none"
          "format=raw"
          "readonly=on"
          "id=${store_tag}"
        ];
      store_device = "virtio-blk-pci,drive=${store_tag},serial=${store_tag}";
      store_arguments = file: {
        image = "-drive ${store_drive file} -device ${store_device}";
        closure = "";
      };
      machine_device_arguments =
        absent_disks: store_file:
        let
          disk_presence = disk: !(elem disk.role absent_disks);
        in
        [
          controller_arguments.${disk_bus}
        ]
        ++ imap0 ordered_drive_arguments (filter disk_presence disks.disks)
        ++ [ (store_arguments store_file).${store_supply} ];
      remaining_blank_arguments =
        absent_disks:
        let
          disk_presence = blank_disk: !(elem blank_disk.role absent_disks);
        in
        [
          controller_arguments.${disk_bus}
        ]
        ++ blank_controller_arguments
        ++ map blank_drive_arguments (filter disk_presence blank_disks);
    in
    {
      inherit (writing) store_closure write_commands;
      store_commands = optionalString (store_supply == "image") store_image_commands;
      device_arguments = machine_device_arguments [ ] "${store_image}/store.erofs";
      gate_device_arguments = machine_device_arguments [ ] "store.erofs";
      remaining_device_arguments =
        absent_disks: machine_device_arguments absent_disks "store.erofs";
      inherit blank_drive_arguments blank_controller_arguments;
      blank_device_arguments = remaining_blank_arguments [ ];
      inherit remaining_blank_arguments;
    };
  emulation = {
    inherit
      payload
      store_share
      report_script
      report_program
      report_invocation
      rest_invocation
      power_off_invocation
      retried_invocation
      account_process_probe
      login_program
      login_service_wait
      probe_retry_bound
      probe_step
      probe_summary
      probe_success_report
      probe_completion
      session_output_commands
      machine_outcome
      storage_fingerprint
      ;
    system = {
      platform.adapter = "linux";
      users.adapter = "account_database";
      hardware = {
        disks.system.serial = "cymenixos-system";
        firmware.platform.adapter = "libreboot";
        processor.adapter = "amd";
      };
      startup.bootloader = {
        adapter = "grub_libreboot";
        menu.timeout = 0;
      };
      storage = {
        adapter = "linux";
        root = {
          pool = "system";
          partition = "root";
        };
        pools.system = {
          adapter = "gpt";
          disks = [ "system" ];
          partitions.root = {
            position = 1;
            filesystem.adapter = "ext4";
          };
        };
        disks.adapter = "image";
        shares.store = store_share;
      };
    };
    console_flavor = {
      startup = {
        kernel = {
          adapter = "linux";
          parameters = [ "quiet" ];
        };
        initramfs.adapter = "cpio";
        init.adapter = "runit";
      };
      base = {
        userland.adapter = "gnu";
        logging.adapter = "svlogd";
      };
      hardware.devices.adapter = "eudev";
      security = {
        authentication.stack.adapter = "linux_pam";
        secrets.adapter = [ "age" ];
      };
      session.login = {
        adapter = "agetty";
        adapters.agetty.terminals = [ "ttyS0" ];
      };
      identity.host_name = {
        adapter = "linux";
        name = "cymenixos";
      };
      virtualization.hardware.adapter = [ "qemu" ];
    };
    gate =
      {
        name,
        machine,
        report_tag,
        success_report,
        boot_report ? "",
        prerequisite_reports ? [ ],
        memory ? "1024",
        boot_source ? "payload",
        boot_payload ? payload,
        firmware_image ? null,
        board ? "pc",
        disk_bus ? "virtio",
        disk_size ? null,
        store_supply ? "image",
        disk_passphrase ? null,
        root_preparation ? null,
        disk_preparation ? null,
        closure_roots ? [ ],
        console_inputs ? [ ],
        host_inputs ? [ ],
        subsequent_boots ? [ ],
        display_arguments ? "",
        error_reports ? [ ],
        success_commands ? "",
        blank_disks ? [ ],
        probe_bound_seconds ? default_probe_bound_seconds,
        error_commands ? "",
        rescue_expectation ? false,
        emulator ? machine_emulator,
        firmware_variables ? null,
        trusted_platform_module ? false,
      }:
      let
        measuring_firmware = OVMF.override { tpmSupport = true; };
        uefi_firmware = if trusted_platform_module then measuring_firmware else OVMF;
        module_arguments = optionalString trusted_platform_module (
          "-chardev socket,id=module,path=module.socket "
          + "-tpmdev emulator,id=module,chardev=module -device tpm-tis,tpmdev=module"
        );
        module_start = optionalString trusted_platform_module ''
          mkdir --parents module_state
          rm --force module.socket
          swtpm socket --tpm2 --tpmstate dir=module_state \
            --ctrl type=unixio,path=module.socket --flags startup-clear &
          module_deadline=$(($(date +%s%N) + 300000000000))
          until [ -S module.socket ]; do
            if [ "$(date +%s%N)" -ge "$module_deadline" ]; then
              echo "error: ${report_tag}: swtpm made no socket within 300 seconds" >&2
              exit 1
            fi
            sleep 0.05
          done
        '';
        invocation_error_report = "error: [^ ]+: .* ended with status [0-9]+";
        package_progress_report = "cymenixos: package [0-9]+ of [0-9]+ copied: ";
        invocation_error_reports = optional (
          !rescue_expectation
        ) invocation_error_report;
        machine_error_reports = invocation_error_reports ++ [
          "Kernel panic"
          "BUG: "
          "Oops: "
          "general protection fault"
          "[Ff]atal"
          "FATAL"
          "error: probe:"
        ];
        every_error_report = machine_error_reports ++ error_reports;
        default_flavor = machine.flavors.${machine.default_flavor};
        kernel_command_line = concatStringsSep " " default_flavor.parameters;
        inherit (default_flavor) kernel initramfs;
        disks =
          machine.outcome.interfaces."system.storage.disks"
            or (throw "an image of the disks needs a machine that states system.storage.disks");
        inherit (disks) early_archive;
        early_archive_presence = early_archive != null;
        initial_ramdisk = if early_archive_presence then "initrd.img" else initramfs;
        initial_ramdisk_commands = optionalString early_archive_presence ''
          cat ${early_archive} ${initramfs} > ${initial_ramdisk}
        '';
        kernel_arguments = "-kernel ${kernel} -initrd ${initial_ramdisk}";
        boot_arguments = {
          payload = "-cdrom ${boot_payload} -boot d";
          firmware = "-bios ${firmware_image}";
          disk = "-boot c";
          uefi = "-bios ${uefi_firmware.fd}/FV/OVMF.fd -boot c";
          persistent_uefi = concatStringsSep " " [
            "-drive if=pflash,format=raw,unit=0,readonly=on,file=${persistent_code}"
            "-drive if=pflash,format=raw,unit=1,file=${persistent_variable_file}"
            "-action reboot=reset"
            "-boot c"
          ];
          optical_disc = "-boot d";
          kernel = "${kernel_arguments} -append '${kernel_command_line}'";
        };
        setup = disk_setup {
          inherit
            machine
            board
            disk_bus
            disk_size
            store_supply
            disk_passphrase
            root_preparation
            closure_roots
            report_tag
            blank_disks
            ;
          closure_room = gate_closure_room;
          disk_boot = boot_source == "disk";
        };
        disk_file = disk: disk.file;
        disk_files = concatMapStringsSep " " disk_file disks.disks;
        disk_preparation_commands = optionalString (disk_preparation != null) ''
          ${disk_preparation} ${disk_files}
        '';
        disk_copy_commands = ''
          ${setup.write_commands}${disk_preparation_commands}${setup.store_commands}
        '';
        first_boot = {
          inherit
            console_inputs
            host_inputs
            prerequisite_reports
            success_report
            boot_report
            probe_bound_seconds
            ;
        };
        boots = [ first_boot ] ++ subsequent_boots;
        boot_count = length boots;
        boot_list_commands = concatStringsSep "" (imap1 boot_lists boots);
        boot_inputs = boot: boot.console_inputs or [ ];
        boot_host_inputs = boot: boot.host_inputs or [ ];
        host_command = input: escapeShellArg input.command;
        console_presence = boot_inputs first_boot != [ ] || subsequent_boots != [ ];
        console_arguments =
          if console_presence then
            [
              "-chardev socket,id=console,path=console.socket,server=on,wait=off,logfile=serial.log"
              "-serial chardev:console"
            ]
          else
            [ "-serial file:serial.log" ];
        input_prompt = input: escapeShellArg input.prompt;
        input_text = input: escapeShellArg input.text;
        concealment_presence = input: input.concealment or false;
        concealed_inputs = boot: filter concealment_presence (boot_inputs boot);
        quoted_report = report: "'${report}'";
        boot_lists = ordinal: boot: ''
          prompts_${toString ordinal}=(${
            concatMapStringsSep " " input_prompt (boot_inputs boot)
          })
          texts_${toString ordinal}=(${
            concatMapStringsSep " " input_text (boot_inputs boot)
          })
          concealed_texts_${toString ordinal}=(${
            concatMapStringsSep " " input_text (concealed_inputs boot)
          })
          host_prompts_${toString ordinal}=(${
            concatMapStringsSep " " input_prompt (boot_host_inputs boot)
          })
          host_commands_${toString ordinal}=(${
            concatMapStringsSep " " host_command (boot_host_inputs boot)
          })
          reports_${toString ordinal}=(${
            concatMapStringsSep " " quoted_report (
              (boot.prerequisite_reports or [ ]) ++ [ boot.success_report ]
            )
          })
          errors_${toString ordinal}=${escapeShellArg (boot_error_pattern boot)}
          marks_${toString ordinal}=${escapeShellArg (boot.boot_report or "")}
          exemptions_${toString ordinal}=${escapeShellArg (boot_exemption_pattern boot)}
          attachments_${toString ordinal}=(${
            concatMapStringsSep " " escapeShellArg (boot_attachment_words boot)
          })
          endings_${toString ordinal}=${escapeShellArg (boot.ending or "cut")}
          probe_bounds_${toString ordinal}=${
            toString ((boot.probe_bound_seconds or default_probe_bound_seconds) * 1000)
          }
          sources_${toString ordinal}=(${source_arguments boot})
          boot_bounds_${toString ordinal}=${
            toString (boot_bound_milliseconds + (boot.wait_seconds or 0) * 1000)
          }
        '';
        persistent_code = "${uefi_firmware.fd}/FV/OVMF_CODE.fd";
        persistent_variable_file = "uefi_variables.fd";
        persistent_source_presence = any (
          boot: (boot.boot_source or boot_source) == "persistent_uefi"
        ) boots;
        persistent_variable_commands = optionalString persistent_source_presence ''
          install --mode 0644 ${uefi_firmware.fd}/FV/OVMF_VARS.fd ${persistent_variable_file}
        '';
        secure_firmware = OVMF.override { secureBoot = true; };
        secure_code = "${secure_firmware.fd}/FV/OVMF_CODE.fd";
        secure_arguments =
          variables:
          concatStringsSep " " [
            "-global driver=cfi.pflash01,property=secure,value=on"
            "-drive if=pflash,format=raw,unit=0,readonly=on,file=${secure_code}"
            "-drive if=pflash,format=raw,unit=1,snapshot=on,file=${variables}"
            "-boot c"
          ];
        source_arguments =
          boot:
          let
            source = boot.boot_source or boot_source;
          in
          if source == "secure_uefi" then
            secure_arguments (boot.firmware_variables or firmware_variables)
          else
            boot_arguments.${source};
        boot_attachment_words =
          boot:
          if boot ? absent_blank_disks then
            argument_words (setup.remaining_blank_arguments boot.absent_blank_disks)
          else if boot ? absent_disks then
            argument_words (setup.remaining_device_arguments boot.absent_disks)
          else
            attachment_words.${boot.attachment or "every_disk"};
        word_presence = word: word != "";
        argument_words =
          arguments:
          filter word_presence (splitString " " (concatStringsSep " " arguments));
        blank_image_command =
          blank_disk:
          optionalString ((blank_disk.image or null) != null) ''
            install --mode 0644 ${blank_disk.image} ${blank_file blank_disk}
          '';
        blank_file_command =
          blank_disk:
          let
            file = blank_file blank_disk;
          in
          ''
            ${blank_image_command blank_disk}truncate --size ${blank_disk.size} ${file}
          '';
        blank_file_commands = concatMapStrings blank_file_command blank_disks;
        attachment_words = {
          every_disk = argument_words (
            setup.gate_device_arguments
            ++ setup.blank_controller_arguments
            ++ map setup.blank_drive_arguments blank_disks
          );
          blank_disks = argument_words setup.blank_device_arguments;
        };
        boot_exemption_pattern =
          boot:
          concatStringsSep "|" (
            [ package_progress_report ] ++ boot.error_exemptions or [ ]
          );
        boot_error_pattern =
          boot: concatStringsSep "|" (every_error_report ++ (boot.error_reports or [ ]));
        input_commands = optionalString console_presence ''
          if [ "$input_index" -lt "''${#prompts[@]}" ]; then
            prompt="''${prompts[$input_index]}"
            if grep --quiet --text --fixed-strings "$prompt" serial.log; then
              input_text="''${texts[$input_index]}"$'\r'
              for ((position = 0; position < ''${#input_text}; position++)); do
                printf '%s' "''${input_text:position:1}"
                sleep 0.02
              done | socat -u - UNIX-CONNECT:console.socket
              input_milliseconds=$((($(date +%s%N) - boot_start) / 1000000))
              input_seconds=$(format_seconds "$input_milliseconds")
              echo "${report_tag}: input for '$prompt' typed" \
                "(boot $boot_ordinal, $input_seconds)"
              input_index=$((input_index + 1))
            fi
          fi
        '';
        host_input_commands = ''
          if [ "$host_index" -lt "''${#host_prompts[@]}" ]; then
            host_prompt="''${host_prompts[$host_index]}"
            if grep --quiet --text --fixed-strings "$host_prompt" serial.log; then
              host_command="''${host_commands[$host_index]}"
              (
                if ! bash -c "$host_command"; then
                  echo "$host_prompt" >> host_failures
                fi
              ) &
              echo "${report_tag}: host input for '$host_prompt' started" \
                "(boot $boot_ordinal)"
              host_index=$((host_index + 1))
            fi
          fi
        '';
        boot_ordinals = genList (index: index + 1) boot_count;
        boot_invocation = ordinal: ''
          boot_machine ${toString ordinal}
        '';
        qemu_arguments = concatStringsSep " " (
          [
            "-machine ${board},accel=kvm:tcg"
            "-global isa-fdc.fdtypeA=none"
            "-cpu host"
            "-smp 4"
            "-m ${memory}"
            display_arguments
            module_arguments
            "-display none"
            "-no-reboot"
          ]
          ++ console_arguments
        );
      in
      if machine.errors != [ ] then
        throw (error_text machine.errors)
      else
        stdenvNoCC.mkDerivation {
          inherit name;
          dontUnpack = true;
          nativeBuildInputs = [
            openssh
            emulator
            socat
            erofs-utils
          ]
          ++ optional trusted_platform_module swtpm;
          requiredSystemFeatures = [ "kvm" ];
          buildPhase = ''
            format_seconds() {
              tenths=$((($1 + 50) / 100))
              printf '%d.%ds' "$((tenths / 10))" "$((tenths % 10))"
            }
            finished_lines() {
              {
                cat "$1"
                printf x
              } | sed '$d'
            }
            find_reports() {
              for report in "$@"; do
                if ! ${serial_search} "$report" serial.log; then
                  return 1
                fi
              done
            }
            ${disk_copy_commands}${blank_file_commands}
            ${persistent_variable_commands}${boot_list_commands}
            ${initial_ramdisk_commands}
            source ${progress_bound}
            qemu_running() {
              jobs -pr | grep --quiet --line-regexp "$qemu"
            }
            qemu_stop() {
              kill "$qemu"
              stop_deadline=$(($(date +%s%N) + 5000000000))
              while qemu_running && [ "$(date +%s%N)" -lt "$stop_deadline" ]; do
                sleep 0.05
              done
              if qemu_running; then
                echo "${report_tag}: qemu ignored its stop, so it is killed" >&2
                kill -KILL "$qemu"
              fi
            }
            boot_machine() {
              boot_ordinal="$1"
              local -n prompts="prompts_$boot_ordinal"
              local -n texts="texts_$boot_ordinal"
              local -n concealed_texts="concealed_texts_$boot_ordinal"
              local -n host_prompts="host_prompts_$boot_ordinal"
              local -n host_commands="host_commands_$boot_ordinal"
              local -n reports="reports_$boot_ordinal"
              local -n error_pattern="errors_$boot_ordinal"
              local -n exemption_pattern="exemptions_$boot_ordinal"
              local -n boot_mark="marks_$boot_ordinal"
              local -n attachment_arguments="attachments_$boot_ordinal"
              local -n probe_bound="probe_bounds_$boot_ordinal"
              local -n boot_bound="boot_bounds_$boot_ordinal"
              local -n ending="endings_$boot_ordinal"
              local -n source_arguments="sources_$boot_ordinal"
              input_index=0
              host_index=0
              if [ -e serial.log ]; then
                mv serial.log "serial-$((boot_ordinal - 1)).log"
              fi
              rm --force console.socket
              touch serial.log
              ${module_start}boot_start=$(date +%s%N)
              boot_milliseconds=""
              qemu-system-x86_64 ${qemu_arguments} "''${source_arguments[@]}" \
                "''${attachment_arguments[@]}" &
              qemu=$!
              bound_start "$qemu" "$boot_bound"
              tail --pid="$qemu" --follow=name --lines=+1 serial.log |
                sed --unbuffered 's/[\r\x00]//g; s/\x1b\[[0-9;?]*[A-Za-z]//g' |
                sed --unbuffered "s/^/${report_tag}: console: /" &
              console_stream=$!
              outcome="timed out"
              console_error=""
              until bound_passed; do
                if [ -z "$boot_milliseconds" ] && [ -n "$boot_mark" ] &&
                  ${serial_search} "$boot_mark" serial.log; then
                  boot_milliseconds=$((($(date +%s%N) - boot_start) / 1000000))
                  bound_start "$qemu" "$probe_bound"
                fi
                if finished_lines serial.log |
                  grep --text --extended-regexp "$error_pattern" |
                  grep --text --extended-regexp --invert-match "$exemption_pattern" |
                  grep --text --count . > /dev/null; then
                  console_error="error on console"
                  outcome="$console_error"
                  finished_lines serial.log |
                    grep --text --extended-regexp "$error_pattern" |
                    grep --text --extended-regexp --invert-match "$exemption_pattern" |
                    head --lines 3 | sed "s/^/${report_tag}: error line: /" >&2
                  break
                fi
                if find_reports "''${reports[@]}"; then
                  outcome=success
                  break
                fi
                ${input_commands}${host_input_commands}if [ -s host_failures ]; then
                  echo "error: ${report_tag}: host input for '$(head -n 1 host_failures)'" \
                    "failed (boot $boot_ordinal)" >&2
                  exit 1
                fi
                if ! qemu_running; then
                  outcome="qemu ended"
                  break
                fi
                sleep 0.05
              done
              if [ -n "$console_error" ] && [ "$outcome" = success ]; then
                outcome="$console_error"
              fi
              run_milliseconds=$((($(date +%s%N) - boot_start) / 1000000))
              run_seconds=$(format_seconds "$run_milliseconds")
              limit_text="limit $((boot_bound / 1000))s"
              if [ "$outcome" = success ] && [ "$ending" = power_off ]; then
                bound_start "$qemu" ${toString boot_bound_milliseconds}
                while qemu_running; do
                  if bound_passed; then
                    break
                  fi
                  sleep 0.05
                done
                if qemu_running; then
                  outcome="no power off"
                fi
              fi
              if [ -n "$bound_reason" ]; then
                limit_text="$limit_text, $bound_reason"
              fi
              if qemu_running; then
                qemu_stop
              fi
              if wait "$qemu"; then
                qemu_status=0
              else
                qemu_status=$?
              fi
              if ! wait "$console_stream"; then
                echo "error: ${report_tag}: console stream of boot $boot_ordinal" \
                  "ended with status $?" >&2
                exit 1
              fi
              echo "${report_tag}: boot $boot_ordinal qemu exited" \
                "(status $qemu_status)"
              for disk_file in ./*.raw; do
                if [ -e "$disk_file" ]; then
                  echo "${report_tag}: $(du --human-readable "$disk_file")"
                fi
              done
              if [ -s host_failures ]; then
                echo "error: ${report_tag}: host input for '$(head -n 1 host_failures)'" \
                  "failed (boot $boot_ordinal)" >&2
                exit 1
              fi
              tr --delete '\r\000' < serial.log |
                sed --expression 's/\x1b\[[0-9;?]*[A-Za-z]//g' \
                  --expression '/^[[:space:]]*$/d' > console.txt
              if ! grep --text "${report_tag}:\|probe:\|cymenixos" console.txt; then
                echo "${report_tag}: console silent"
              fi
              for report in "''${reports[@]}"; do
                awk -v report="$report" -v tag="${report_tag}: report: " \
                  'index($0, report) { print tag $0; exit }' console.txt
              done
              if [ "$outcome" != success ]; then
                if ! grep --text --extended-regexp "$error_pattern" console.txt |
                  grep --text --extended-regexp --invert-match "$exemption_pattern"; then
                  echo "${report_tag}: no error on console"
                fi
                tail --lines 30 console.txt
                ${error_commands}
                if [ -n "$boot_milliseconds" ]; then
                  boot_seconds=$(format_seconds "$boot_milliseconds")
                  limit_text="ready after $boot_seconds, $limit_text"
                fi
                echo "error: ${report_tag}: boot $boot_ordinal $outcome" \
                  "after $run_seconds ($limit_text)"
                exit 1
              fi
              for concealed_text in "''${concealed_texts[@]}"; do
                if grep --quiet --text --fixed-strings "$concealed_text" serial.log; then
                  echo "error: ${report_tag}: boot $boot_ordinal echoed a concealed input" \
                    "on the console"
                  exit 1
                fi
              done
              if [ -z "$boot_milliseconds" ]; then
                echo "${report_tag}: boot $boot_ordinal ready after $run_seconds" \
                  "($limit_text)"
              else
                boot_seconds=$(format_seconds "$boot_milliseconds")
                echo "${report_tag}: boot $boot_ordinal ready after $boot_seconds" \
                  "($limit_text), probes done after $run_seconds"
              fi
            }
            ${concatMapStrings boot_invocation boot_ordinals}${success_commands}
          '';
          installPhase = ''
            touch "$out"
          '';
        };
    window =
      {
        name,
        machine,
        firmware_image,
        remote_shell,
        memory ? "4096",
        board ? "pc",
        disk_bus ? "ahci",
        disk_passphrase ? null,
        passphrase_prompt ? "Enter passphrase for",
        boot_signing ? null,
        display_arguments ? [
          "-device virtio-vga-gl,addr=0x2,xres=1920,yres=1080"
          "-display gtk,gl=on,zoom-to-fit=on,show-menubar=off"
        ],
      }:
      let
        inherit (machine) generation;
        inherit (remote_shell) account port authorized_keys_file;
        disks =
          machine.outcome.interfaces."system.storage.disks"
            or (throw "an image of the disks needs a machine that states system.storage.disks");
        fingerprint = storage_fingerprint machine.outcome.manifest;
        store_closure = closureInfo { rootPaths = [ generation ]; };
        root_preparation = writeShellApplication {
          name = "${name}-root-preparation";
          runtimeInputs = [ coreutils ];
          text = ''
            root="$1"
            key_file="$root"${escapeShellArg authorized_keys_file}
            mkdir --parents "$(dirname "$key_file")"
            cp access_key.pub "$key_file"
            chmod 0644 "$key_file"
            ${optionalString (boot_signing != null) ''${getExe boot_signing} "$root"''}
          '';
        };
        signing_commands = optionalString (boot_signing != null) ''
          if ! nix_command copy --no-check-sigs --to ${escapeShellArg store_url} \
            ${boot_signing}; then
            echo "error: ${name}: copy of the boot signing failed" >&2
            return 1
          fi
          if ! ${remote_command} sudo ${getExe boot_signing} /; then
            echo "error: ${name}: signing of the boot files failed" >&2
            return 1
          fi
        '';
        setup = disk_setup {
          inherit
            machine
            board
            disk_bus
            disk_passphrase
            ;
          disk_size = null;
          store_supply = "closure";
          root_preparation = getExe root_preparation;
          closure_roots = [ ];
          closure_room = window_closure_room;
          report_tag = name;
        };
        disk_names = concatMapStringsSep " " (
          disk: escapeShellArg disk.file
        ) disks.disks;
        forwarding = "hostfwd=tcp:127.0.0.1:${toString port}-:22";
        console_socket = "path=console.socket,server=on,wait=off,logfile=serial.log";
        window_arguments = concatStringsSep " " (
          [
            "-machine ${board},accel=kvm"
            "-nodefaults"
            "-cpu host"
            "-smp 4"
            "-m ${memory}"
            "-bios ${firmware_image}"
          ]
          ++ display_arguments
          ++ [
            "-usb"
            "-device usb-tablet"
            "-audiodev pipewire,id=sound"
            "-device intel-hda,addr=0x4"
            "-device hda-duplex,audiodev=sound"
            "-netdev user,id=network,${forwarding}"
            "-device e1000e,netdev=network,addr=0x3"
            "-chardev socket,id=console,${console_socket}"
            "-serial chardev:console"
          ]
          ++ setup.device_arguments
        );
        passphrase_commands = optionalString (disk_passphrase != null) ''
          type_passphrases &
        '';
        store_url = "ssh-ng://${account}@127.0.0.1?remote-program=sudo%20nix-daemon";
        reserve_bytes = toString storage_reserve_bytes;
        reboot_report = ", use boot";
        remote_command = ''ssh "''${shell_options[@]}" ${account}@127.0.0.1'';
        disk_check = disk: ''
          if [ ! -e ${escapeShellArg disk.file} ]; then
            disk_presence=absent
          fi
        '';
        disk_checks = concatMapStrings disk_check disks.disks;
        flavor_link = "${generation}/flavors/${machine.default_flavor}";
      in
      if machine.errors != [ ] then
        throw (error_text machine.errors)
      else
        writeShellApplication {
          inherit name;
          runtimeInputs = [
            coreutils
            gawk
            gnugrep
            machine_emulator
            nix
            openssh
            socat
          ];
          text = ''
            directory="''${1:-''${XDG_DATA_HOME:-$HOME/.local/share}/${name}}"
            mkdir --parents "$directory"
            cd "$directory"
            generation_record=generation.txt
            storage_record=storage.txt
            if [ ! -e access_key ]; then
              ssh-keygen -q -t ed25519 -N "" -C ${name} -f access_key
            fi
            shell_options=(
              -F none
              -i "$PWD/access_key"
              -p ${toString port}
              -o IdentitiesOnly=yes
              -o BatchMode=yes
              -o ConnectTimeout=5
              -o StrictHostKeyChecking=no
              -o UserKnownHostsFile=/dev/null
              -o LogLevel=ERROR
            )
            export NIX_SSHOPTS="''${shell_options[*]}"
            shorten_generation() {
              basename "$1" | cut --characters 1-12
            }
            format_bytes() {
              awk -v bytes="$1" 'BEGIN {
                split("B KiB MiB GiB TiB", units, " ")
                unit = 1
                while (bytes >= 1024 && unit < 5) {
                  bytes /= 1024
                  unit += 1
                }
                printf "%.1f %s", bytes, units[unit]
              }'
            }
            generation_name=$(shorten_generation ${generation})
            nix_command() {
              nix --extra-experimental-features nix-command "$@"
            }
            write_disk() {
              rm --force ${disk_names} "$generation_record" "$storage_record"
              if [ -e root ]; then
                chmod --recursive u+w root
                rm --recursive root
              fi
              ${setup.write_commands}
              rm --force passphrase.txt
              echo ${generation} > "$generation_record"
              echo ${fingerprint} > "$storage_record"
            }
            type_passphrases() {
              typed_count=0
              prompt=${escapeShellArg passphrase_prompt}
              while [ -e "/proc/$qemu" ]; do
                prompt_count=0
                if grep --quiet --text --fixed-strings "$prompt" serial.log; then
                  prompt_count=$(grep --count --text --fixed-strings "$prompt" serial.log)
                fi
                if [ "$prompt_count" -gt "$typed_count" ]; then
                  passphrase_text=${escapeShellArg disk_passphrase}$'\r'
                  for ((position = 0; position < ''${#passphrase_text}; position++)); do
                    printf '%s' "''${passphrase_text:position:1}"
                    sleep 0.02
                  done | socat -u - UNIX-CONNECT:console.socket
                  typed_count=$prompt_count
                  echo "${name}: passphrase entered ($((SECONDS - machine_start))s)"
                fi
                sleep 0.2
              done
            }
            start_machine() {
              rm --force console.socket
              : > serial.log
              qemu-system-x86_64 ${window_arguments} &
              qemu=$!
              machine_start=$SECONDS
              tail --follow --pid="$qemu" serial.log &
              ${passphrase_commands}
            }
            stop_machine() {
              kill "$qemu"
              if wait "$qemu"; then
                qemu_status=0
              else
                qemu_status=$?
              fi
              echo "${name}: qemu exited (status $qemu_status)"
            }
            await_shell() {
              shell_deadline=$((SECONDS + 300))
              until ${remote_command} true 2>> shell.log; do
                if [ "$SECONDS" -ge "$shell_deadline" ]; then
                  echo "error: ${name}: no remote shell after 300s (shell.log)" >&2
                  return 1
                fi
                sleep 1
              done
              echo "${name}: remote shell ready ($((SECONDS - machine_start))s)"
            }
            await_generation() {
              generation_deadline=$((SECONDS + 300))
              flavor_generation=$(readlink --canonicalize ${flavor_link})
              running_generation=""
              until [ "$running_generation" = "$flavor_generation" ]; do
                if [ "$SECONDS" -ge "$generation_deadline" ]; then
                  running_name=$(shorten_generation "$running_generation")
                  flavor_name=$(shorten_generation "$flavor_generation")
                  echo "error: ${name}: running $running_name, not $flavor_name," \
                    "after 300s" >&2
                  return 1
                fi
                sleep 1
                if ! running_generation=$(${remote_command} cat \
                  /run/cymenixos/current_generation 2>> shell.log); then
                  running_generation=""
                fi
              done
              running_name=$(shorten_generation "$running_generation")
              echo "${name}: running $running_name ($((SECONDS - machine_start))s)"
            }
            deploy_generation() {
              echo "${name}: deploying $generation_name over $recorded_name"
              if ! await_shell; then
                return 1
              fi
              if ! missing_paths=$(${remote_command} sudo xargs nix-store --check-validity \
                --print-invalid < ${store_closure}/store-paths); then
                echo "error: ${name}: no list of missing paths" >&2
                return 1
              fi
              missing_bytes=0
              missing_count=0
              if [ -n "$missing_paths" ]; then
                if ! path_sizes=$(printf '%s\n' "$missing_paths" |
                  nix_command path-info --size --stdin); then
                  echo "error: ${name}: no size of missing paths" >&2
                  return 1
                fi
                missing_bytes=$(printf '%s\n' "$path_sizes" |
                  awk "{ total += \$2 } END { print total + 0 }")
                missing_count=$(printf '%s\n' "$missing_paths" | wc --lines)
              fi
              if ! free_text=$(${remote_command} df --output=avail --block-size=1 /nix/store); then
                echo "error: ${name}: no free space of store" >&2
                return 1
              fi
              free_bytes=$(printf '%s\n' "$free_text" | tail --lines 1 | tr --delete ' ')
              missing_size=$(format_bytes "$missing_bytes")
              free_size=$(format_bytes "$free_bytes")
              if [ $((missing_bytes + ${reserve_bytes})) -gt "$free_bytes" ]; then
                echo "${name}: no room for $missing_size ($free_size free), rewriting disk"
                return 2
              fi
              if [ "$missing_count" -gt 0 ]; then
                echo "${name}: copying $missing_count paths, $missing_size ($free_size free)"
              fi
              if ! nix_command copy --no-check-sigs --to ${escapeShellArg store_url} \
                ${generation}; then
                echo "error: ${name}: copy of $generation_name failed" >&2
                return 1
              fi
              if [ "$missing_count" -gt 0 ]; then
                echo "${name}: copied $generation_name ($((SECONDS - machine_start))s)"
              fi
              if ${remote_command} sudo cymenixos switch ${generation} 2> switch.log; then
                cat switch.log
                ${signing_commands}echo "${name}: switched to $generation_name" \
                  "($((SECONDS - machine_start))s)"
              else
                cat switch.log >&2
                if ! grep --quiet --fixed-strings ${escapeShellArg reboot_report} switch.log; then
                  return 1
                fi
                if ! ${remote_command} sudo cymenixos boot ${generation}; then
                  return 1
                fi
                ${signing_commands}echo "${name}: rebooting into $generation_name"
                if ! ${remote_command} sudo reboot; then
                  echo "${name}: remote shell closed by reboot"
                fi
              fi
              if ! await_generation; then
                return 1
              fi
              echo ${generation} > "$generation_record"
            }
            recorded_storage=""
            if [ -e "$storage_record" ]; then
              recorded_storage=$(cat "$storage_record")
            fi
            disk_presence=present
            ${disk_checks}if [ "$disk_presence" = absent ] ||
              [ "$recorded_storage" != ${fingerprint} ]; then
              write_disk
            fi
            recorded_generation=$(cat "$generation_record")
            recorded_name=$(shorten_generation "$recorded_generation")
            start_machine
            if [ "$recorded_generation" != ${generation} ]; then
              if deploy_generation; then
                echo "${name}: ready"
              else
                deployment_status=$?
                if [ "$deployment_status" -eq 2 ]; then
                  stop_machine
                  write_disk
                  start_machine
                else
                  echo "error: ${name}: deployment of $generation_name failed," \
                    "running $recorded_name" >&2
                fi
              fi
            fi
            wait "$qemu"
          '';
        };
  };
  installation = import ./installation {
    inherit
      closureInfo
      core
      coreutils
      efibootmgr
      kmod
      lib
      linkFarm
      lvm2
      nix
      shadow
      util-linux
      writeShellApplication
      ;
    inherit (emulation) gate rest_invocation;
    disk_image = disk_image.image;
  };
  test_card = callPackage ./test_card { };
  test_pinentry = callPackage ./test_pinentry { };
  installation_flavor = callPackage ./installation_flavor {
    inherit
      core
      cymenixos_program
      test_pinentry
      ;
    inherit (emulation) report_program rest_invocation console_flavor;
  };
  console_error_reports = import ./console_errors;
  emulated_form = import ./emulated_form {
    inherit
      lib
      machine_value
      realization_offers
      channels
      ;
  };
  card_secret = "${test_card}/card_secret.asc";
  boot_signing = callPackage ./boot_signing { inherit card_secret; };
  coreboot_image = callPackage ./coreboot_image { };
  flash_image =
    machine:
    callPackage ./flash_image {
      inherit coreboot_image card_secret;
      flash_writer =
        machine.outcome.interfaces."system.hardware.firmware.flash".writer;
    };
  secret_replacement = import ./secret_replacement {
    inherit
      callPackage
      lib
      machine_value
      realization_offers
      channels
      paths
      ;
  };
  probe_sequence = callPackage ./machine_check/probes {
    inherit core realization_offers channels;
    inherit (emulation)
      probe_retry_bound
      probe_step
      probe_summary
      probe_success_report
      ;
  };
  progress_bound = callPackage ./progress_bound { };
  deploy_rehearsal = callPackage ./deploy_rehearsal {
    inherit progress_bound;
    inherit
      core
      machine_value
      disk_setup
      card_emulator
      ;
    inherit (emulation)
      system
      console_flavor
      report_program
      rest_invocation
      ;
    closure_room = gate_closure_room;
  };
  machine_check = import ./machine_check {
    inherit
      lib
      machine_value
      emulation
      probe_sequence
      secret_replacement
      installation_flavor
      card_emulator
      console_error_reports
      emulated_form
      flash_image
      test_card
      boot_signing
      deploy_rehearsal
      ;
  };
  card_store = canokey-qemu.overrideAttrs (previous: {
    patches = (previous.patches or [ ]) ++ [
      ./foreign_code/canokey-store-mount.patch
    ];
  });
  machine_emulator = qemu_kvm.override { uringSupport = false; };
  card_emulator = machine_emulator.override {
    canokeySupport = true;
    canokey-qemu = card_store;
  };
in
emulation
// {
  inherit
    installation
    test_card
    test_pinentry
    boot_signing
    flash_image
    machine_emulator
    card_emulator
    installation_flavor
    console_error_reports
    emulated_form
    secret_replacement
    machine_check
    deploy_rehearsal
    ;
}
