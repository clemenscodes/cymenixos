{
  busybox,
  coreutils,
  core,
  e2fsprogs,
  elogind,
  grub2,
  lib,
  mtools,
  procps,
  qemu_kvm,
  shadow,
  stdenvNoCC,
  util-linux,
  writeText,
  xorriso,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (lib) getExe;
  payload_menu = writeText "payload.cfg" ''
    serial --unit=0 --speed=115200
    terminal_input serial
    terminal_output serial
    insmod part_gpt
    insmod ext2
    insmod btrfs
    search --no-floppy --set=root --file /boot/grub/grub.cfg
    configfile /boot/grub/grub.cfg
  '';
  payload = stdenvNoCC.mkDerivation {
    name = "payload.iso";
    dontUnpack = true;
    nativeBuildInputs = [
      grub2
      mtools
      xorriso
    ];
    buildPhase = ''
      mkdir --parents iso/boot/grub
      cp ${payload_menu} iso/boot/grub/grub.cfg
      grub-mkrescue --output payload.iso iso
    '';
    installPhase = ''
      cp payload.iso "$out"
    '';
  };
  boot_bound_milliseconds = 20000;
  boot_bound_nanoseconds = boot_bound_milliseconds * 1000000;
  bound_text = "of at most ${toString boot_bound_milliseconds} milliseconds";
  store_access = "security_model=none,readonly=on,mount_tag=store";
  serial_search = "grep --quiet --text --extended-regexp";
  silence_report = "the serial console states no line of the machine.";
  store_share = {
    adapter = "nine_p";
    mount_point = "/nix/store";
    tag = "store";
  };
  inherit (core) process;
  busybox_invocation =
    arguments: process.invocation "${busybox}/bin/busybox" arguments;
  report_invocation =
    text:
    busybox_invocation [
      "echo"
      text
    ];
  rest_invocation = busybox_invocation [
    "sleep"
    "2147483647"
  ];
  successor_step =
    name: invocation: predecessors:
    process.step name invocation { inherit predecessors; };
  retry = {
    interval.milliseconds = 250;
    time_bound.milliseconds = 15000;
  };
  retried_step =
    name: invocation: predecessors:
    process.step name invocation { inherit predecessors retry; };
  account_process_probe =
    account: program:
    process.invocation "${procps}/bin/pgrep" [
      "--uid"
      account
      "--exact"
      program
    ];
  login_probe = process.invocation "${elogind}/bin/loginctl" [
    "--no-pager"
    "list-sessions"
  ];
  account_services_probe = process.invocation "${coreutils}/bin/test" [
    "-S"
    "/run/turnstiled/control.sock"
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
    adapter = "plan";
    output = "console";
    steps = [
      (retried_step "login" login_probe [ ])
      (retried_step "account_services" account_services_probe [ ])
    ];
    handoff = automatic_login account terminal;
    rescue = rest_invocation;
  };
  partition_query = "${util-linux}/bin/partx --show";
  partition_selection = "--noheadings --nr 1 disk.raw";
  root_extent = ''skip="$root_start" count="$root_sectors"'';
  session_output_commands = report_tag: session_log: ''
    root_start=$(${partition_query} --output START ${partition_selection})
    root_sectors=$(${partition_query} --output SECTORS ${partition_selection})
    dd if=disk.raw of=root.raw bs=512 ${root_extent} status=none
    if ! ${e2fsprogs}/bin/e2fsck -fy root.raw; then
      echo "[${report_tag}] the check of the disk replayed its journal."
    fi
    echo "[${report_tag}] the output of the session of alice:"
    ${e2fsprogs}/bin/debugfs -R "cat ${session_log}" root.raw | tail --lines 60
  '';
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
in
{
  inherit
    store_share
    report_invocation
    rest_invocation
    successor_step
    retried_step
    account_process_probe
    login_program
    session_output_commands
    machine_outcome
    ;
  system = {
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
        adapters.linux.parameters = [ "quiet" ];
      };
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      hierarchy.adapter = "linux";
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    hardware.devices.adapter = "eudev";
    session.login = {
      adapter = "agetty";
      terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    virtualization.hardware.adapter = "qemu";
  };
  gate =
    {
      name,
      machine,
      report_tag,
      success_report,
      memory ? "1024",
      boot_source ? "payload",
      display_arguments ? "",
      error_reports ? [ ],
      success_commands ? "",
      error_commands ? "",
    }:
    let
      machine_error_reports = [
        "cymenixos-plan: the step"
        "Kernel panic"
        "\\[${report_tag}\\] the check failed"
      ];
      every_error_report = machine_error_reports ++ error_reports;
      error_pattern = concatStringsSep "|" every_error_report;
      default_flavor = machine.flavors.${machine.default_flavor};
      kernel_command_line = concatStringsSep " " default_flavor.parameters;
      inherit (default_flavor) kernel initramfs;
      kernel_arguments = "-kernel ${kernel} -initrd ${initramfs}";
      boot_arguments = {
        payload = "-cdrom ${payload} -boot d";
        disk = "-boot c";
        kernel = "${kernel_arguments} -append '${kernel_command_line}'";
      };
      disks = machine.outcome.interfaces."system.storage.disks";
      disk_writer = getExe disks.writer;
      drive_arguments =
        disk:
        let
          drive = "file=${disk.file},if=none,format=raw,id=${disk.role}";
          device = "virtio-blk-pci,drive=${disk.role},serial=${disk.serial}";
        in
        "-drive ${drive} -device ${device}";
      qemu_arguments = concatStringsSep " " (
        [
          "-machine accel=kvm:tcg"
          "-cpu host"
          "-smp 4"
          "-m ${memory}"
          display_arguments
          "-display none"
          "-no-reboot"
          "-serial file:serial.log"
        ]
        ++ map drive_arguments disks.disks
        ++ [
          "-virtfs local,path=/nix/store,${store_access}"
          boot_arguments.${boot_source}
        ]
      );
    in
    if machine.errors != [ ] then
      throw (error_text machine.errors)
    else
      stdenvNoCC.mkDerivation {
        inherit name;
        dontUnpack = true;
        nativeBuildInputs = [ qemu_kvm ];
        requiredSystemFeatures = [ "kvm" ];
        buildPhase = ''
          ${disk_writer} ${machine.generation} 1G
          touch serial.log
          boot_start=$(date +%s%N)
          boot_deadline=$((boot_start + ${toString boot_bound_nanoseconds}))
          qemu-system-x86_64 ${qemu_arguments} &
          qemu=$!
          outcome=timeout
          while [ "$(date +%s%N)" -lt "$boot_deadline" ]; do
            if ${serial_search} '${success_report}' serial.log; then
              outcome=success
              break
            fi
            if ${serial_search} '${error_pattern}' serial.log; then
              outcome=error
              break
            fi
            if ! kill -0 "$qemu"; then
              outcome=ending
              break
            fi
            sleep 0.05
          done
          boot_milliseconds=$((($(date +%s%N) - boot_start) / 1000000))
          if kill -0 "$qemu"; then
            kill "$qemu"
          fi
          if wait "$qemu"; then
            qemu_status=0
          else
            qemu_status=$?
          fi
          echo "[${report_tag}] QEMU ended with the status $qemu_status."
          if ! grep --text "\[${report_tag}\]\|cymenixos" serial.log; then
            echo "[${report_tag}] ${silence_report}"
          fi
          if [ "$outcome" != success ]; then
            if ! grep --text --extended-regexp --after-context 5 \
              '${error_pattern}' serial.log; then
              echo "[${report_tag}] the serial console states no error."
            fi
            tail --lines 30 serial.log
            ${error_commands}
            echo "[${report_tag}] the machine ended with the outcome $outcome" \
              "after $boot_milliseconds ${bound_text}."
            exit 1
          fi
          ${success_commands}
          echo "[${report_tag}] the boot took $boot_milliseconds ${bound_text}."
        '';
        installPhase = ''
          touch "$out"
        '';
      };
}
