{
  closureInfo,
  core,
  coreutils,
  disk_image,
  efibootmgr,
  gate,
  kmod,
  lib,
  linkFarm,
  lvm2,
  nix,
  rest_invocation,
  shadow,
  util-linux,
  writeShellApplication,
}:
{
  name,
  platform,
  system,
  flavor,
  stick_serial,
  controller ? "nvme",
  sector_size ? 512,
  board ? "pc",
  disk_size ? "8G",
  environment_volume ? null,
}:
let
  inherit (builtins) attrValues concatStringsSep head;
  inherit (core) process;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    getExe
    optional
    recursiveUpdate
    ;
  firmware_name = system.hardware.firmware.platform.adapter;
  stick_firmwares = {
    uefi = {
      bootloader = "grub_efi";
      partitions.efi = {
        position = 0;
        size = "300M";
        type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
        filesystem = {
          adapter = "vfat";
          mount_point = "/efi";
          options = [ "umask=0077" ];
        };
      };
      settings.efi_system = {
        pool = "stick";
        partition = "efi";
      };
      boot_source = "uefi";
    };
    bios = {
      bootloader = "grub_bios";
      partitions.bios_boot = {
        position = 0;
        size = "1M";
        type = "21686148-6449-6e6f-744e-656564454649";
      };
      settings.bios_boot = {
        pool = "stick";
        partition = "bios_boot";
      };
      boot_source = "disk";
    };
    libreboot = {
      bootloader = "grub_libreboot";
      partitions = { };
      settings = { };
      boot_source = "payload";
    };
  };
  stick_firmware = stick_firmwares.${firmware_name};
  uefi_presence = firmware_name == "uefi";
  disk_records = attrValues system.hardware.disks;
  disk_serials = map (disk: disk.serial) disk_records;
  serial_words = concatStringsSep " " disk_serials;
  serial_arguments = concatMapStringsSep " " escapeShellArg disk_serials;
  rehearsal_flavor = recursiveUpdate flavor {
    virtualization.hardware.adapter = [ "qemu" ];
    session.login.terminals = [ "ttyS0" ];
  };
  target_machine =
    target_flavor:
    platform.machine {
      inherit system;
      flavors = {
        default_flavor = "console";
        console = target_flavor;
      };
    };
  target = target_machine flavor;
  rehearsal_target = target_machine rehearsal_flavor;
  stick_system = {
    users.adapter = "account_database";
    hardware = removeAttrs system.hardware [ "disks" ] // {
      disks.stick.serial = stick_serial;
    };
    startup.bootloader = {
      adapter = stick_firmware.bootloader;
      menu.timeout = 0;
      adapters.${stick_firmware.bootloader} = stick_firmware.settings;
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "stick";
        partition = "root";
      };
      pools.stick = {
        adapter = "gpt";
        disks = [ "stick" ];
        partitions = stick_firmware.partitions // {
          root = {
            position = 1;
            type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
            filesystem = {
              adapter = "ext4";
              adapters.ext4.uuid = "2d6b9e4f-7a1c-4e3b-a5d8-6f0c9b2e1d47";
            };
          };
        };
      };
      disks.adapter = "image";
    };
  };
  command_inputs = [
    coreutils
    efibootmgr
    kmod
    lvm2
    nix
    util-linux
  ];
  environment_presence = environment_volume != null;
  disk_links = ''
    disk_links=()
    serials=(${serial_arguments})
    for serial in "''${serials[@]}"; do
      for link in /dev/disk/by-id/*; do
        name="''${link##*/}"
        stem="''${name%-[0-9]*:[0-9]*}"
        case "$stem" in
          *-part[0-9]*) ;;
          *_"$serial" | *-"$serial") disk_links+=("$link") ;;
        esac
      done
    done
  '';
  commands =
    installed_target:
    let
      cymenixos = "${platform.packages.cymenixos}/bin/cymenixos";
      inherit (installed_target) generation;
      closure = closureInfo { rootPaths = [ generation ]; };
      command =
        name: text:
        writeShellApplication {
          inherit name text;
          runtimeInputs = command_inputs;
        };
      plan_command = command "plan" ''
        exec ${cymenixos} install --plan ${generation} "$@"
      '';
      install_command = command "install" ''
        exec ${cymenixos} install ${generation} --closure ${closure} "$@"
      '';
      modules_command = command "modules" ''
        module_root=${generation}/flavors/console/initramfs_modules
        kernel_versions=("$module_root"/lib/modules/*)
        kernel_version="''${kernel_versions[0]##*/}"
        absence_count=0
        driver_check() {
          local device="$1"
          local subject="$2"
          while [ "$device" != /sys ] && [ "$device" != / ]; do
            if [ -e "$device/driver/module" ]; then
              module_path=$(readlink --canonicalize "$device/driver/module")
              module_name="''${module_path##*/}"
              if modprobe --dirname "$module_root" --set-version "$kernel_version" \
                --show-depends "$module_name"; then
                echo "cymenixos installation: $module_name of $subject is in the initramfs"
              else
                echo "error: cymenixos installation: $module_name of $subject is missing"
                absence_count=$((absence_count + 1))
              fi
            fi
            device="''${device%/*}"
          done
        }
        ${disk_links}
        if [ "''${#disk_links[@]}" -eq 0 ]; then
          echo "error: cymenixos installation: no disk has a serial of ${serial_words}"
          exit 1
        fi
        for link in "''${disk_links[@]}"; do
          block_name=$(readlink --canonicalize "$link")
          block_name="''${block_name##*/}"
          driver_check "$(readlink --canonicalize "/sys/class/block/$block_name/device")" \
            "the disk $link"
        done
        keyboard_count=0
        for input in /sys/class/input/input*; do
          key_words=$(cat "$input/capabilities/key")
          low_word="''${key_words##* }"
          if (((16#$low_word & 16#fffffffe) == 16#fffffffe)); then
            keyboard_count=$((keyboard_count + 1))
            driver_check "$(readlink --canonicalize "$input")" "the keyboard $(cat "$input/name")"
          fi
        done
        if [ "$keyboard_count" -eq 0 ]; then
          echo "error: cymenixos installation: no keyboard found"
          exit 1
        fi
        if [ "$absence_count" -ne 0 ]; then
          echo "error: cymenixos installation: $absence_count modules missing in the initramfs"
          exit 1
        fi
        echo "cymenixos installation: every driver is in the initramfs"
      '';
      entry_command = command "boot_entry" ''
        efi_variables=/sys/firmware/efi/efivars
        if ! mountpoint --quiet "$efi_variables"; then
          mount -t efivarfs efivarfs "$efi_variables"
        fi
        system_type=c12a7328-f81f-11d2-ba4b-00a0c93ec93b
        ${disk_links}
        for link in "''${disk_links[@]}"; do
          disk=$(readlink --canonicalize "$link")
          while read -r partition_path partition_type; do
            if [ "$partition_type" = "$system_type" ]; then
              partition_name="''${partition_path##*/}"
              partition_number=$(cat "/sys/class/block/$partition_name/partition")
              efibootmgr --quiet --create --disk "$disk" --part "$partition_number" \
                --loader '\EFI\BOOT\BOOTX64.EFI' --label cymenixos
            fi
          done < <(lsblk --noheadings --raw --output PATH,PARTTYPE "$disk")
        done
        efibootmgr
      '';
      next_entry_command = command "next_entry" ''
        lvm_configuration='activation { udev_sync = 0 udev_rules = 0 } '
        lvm_configuration+='devices { obtain_device_list_from_udev = 0 }'
        lvm vgchange --quiet --config "$lvm_configuration" --activate y
        lvm vgmknodes --quiet --config "$lvm_configuration"
        mkdir --parents /run/next_entry
        mount ${escapeShellArg environment_volume} /run/next_entry
        text=$'# GRUB Environment Block\nnext_entry=default\n'
        {
          printf '%s' "$text"
          head --bytes $((1024 - ''${#text})) /dev/zero | tr '\0' '#'
        } | dd of=/run/next_entry/grub/grubenv conv=notrunc status=none
        umount /run/next_entry
        lvm vgchange --quiet --config "$lvm_configuration" --activate n
        echo "cymenixos installation: next_entry names default"
      '';
      command_entry = derivation: {
        inherit (derivation) name;
        path = getExe derivation;
      };
      command_set = [
        plan_command
        install_command
        modules_command
      ]
      ++ optional uefi_presence entry_command
      ++ optional environment_presence next_entry_command;
    in
    linkFarm "installation" (map command_entry command_set);
  stick_machine =
    {
      installed_target,
      base_flavor,
      login_terminal,
      console_terminal,
    }:
    let
      command_link = process.invocation "${coreutils}/bin/ln" [
        "--symbolic"
        "--force"
        "--no-dereference"
        "${commands installed_target}"
        "/run/installation"
      ];
      root_login = process.invocation "${util-linux}/bin/agetty" [
        "--autologin"
        "root"
        "--noclear"
        "--login-program"
        "${shadow}/bin/login"
        console_terminal
        "linux"
      ];
      stick_flavor = recursiveUpdate base_flavor {
        session.login.terminals = [ login_terminal ];
        services.programs.installation = {
          adapter = "plan";
          output = "console";
          steps = [ (process.step "installation" command_link { }) ];
          handoff = root_login;
          rescue = rest_invocation;
        };
      };
    in
    platform.machine {
      system = stick_system;
      flavors = {
        default_flavor = "console";
        console = stick_flavor;
      };
    };
  stick = stick_machine {
    installed_target = target;
    base_flavor = flavor;
    login_terminal = "tty2";
    console_terminal = "tty1";
  };
  rehearsal_stick = stick_machine {
    installed_target = rehearsal_target;
    base_flavor = rehearsal_flavor;
    login_terminal = "tty1";
    console_terminal = "ttyS0";
  };
  blank_disk = disk: {
    role = "target_${disk.serial}";
    inherit (disk) serial;
    size = disk_size;
    inherit controller sector_size;
  };
  first_serial = head disk_serials;
  entry_line = if uefi_presence then " && /run/installation/boot_entry" else "";
  next_entry_line =
    if environment_presence then " && /run/installation/next_entry" else "";
  installation_line = concatStringsSep " && " [
    "/run/installation/modules"
    "/run/installation/install --overwrite ${first_serial}"
    "/run/installation/plan${entry_line}${next_entry_line}"
  ];
  entry_reports = optional uefi_presence "Boot[0-9A-F]{4}\\* cymenixos";
  target_boot = {
    attachment = "blank_disks";
    inherit (stick_firmware) boot_source;
    success_report = " login:";
    error_reports = [ "diskfilter writes" ];
  };
in
{
  inherit stick target;
  image = disk_image stick;
  rehearsal = gate {
    inherit name;
    machine = rehearsal_stick;
    report_tag = name;
    inherit board;
    inherit (stick_firmware) boot_source;
    disk_bus = "usb";
    store_placement = "closure";
    blank_disks = map blank_disk disk_records;
    boot_report = "login: root";
    console_inputs = [
      {
        prompt = "bash-";
        text = installation_line;
      }
    ];
    prerequisite_reports = [
      "cymenixos installation: every driver is in the initramfs"
    ]
    ++ entry_reports;
    success_report =
      if environment_presence then
        "cymenixos installation: next_entry names default"
      else
        "cymenixos: present file system";
    error_reports = [
      "error: cymenixos: "
      "error: cymenixos installation: "
    ];
    probe_bound_seconds = 300;
    subsequent_boots = [ target_boot ];
  };
}
