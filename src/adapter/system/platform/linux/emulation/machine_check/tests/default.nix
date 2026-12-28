{ nixpkgs }:
let
  inherit (builtins)
    any
    attrNames
    filter
    head
    match
    replaceStrings
    split
    tryEval
    ;
  inherit (nixpkgs) lib;
  inherit (lib) hasInfix;
  invocation = program: {
    inherit program;
    arguments = [ ];
  };
  installer_system = {
    hardware.disks.system.serial = "cymenixos-system";
    storage = { };
    startup = { };
  };
  boot_partitions = {
    efi_system = {
      pool = "system";
      partition = "efi";
    };
    bios_boot = null;
  };
  storage_machine = storage: modules: machine_configuration: {
    outcome = {
      realizations."system.startup.bootloader" = { inherit boot_partitions; };
      interfaces = {
        "system.hardware.firmware.platform".start = "efi_application";
        "system.storage.disks".storage = storage;
        "flavors.desktop.startup.initramfs".modules = modules;
      };
    };
    homes = { };
    flavor_order = [ "desktop" ];
    generation = {
      outPath = "/generation";
      configuration = machine_configuration;
    };
  };
  driver_check =
    storage: modules:
    import ../. {
      inherit lib;
      machine_value = storage_machine storage modules;
      emulation = {
        gate = arguments: arguments;
        window = arguments: arguments;
        power_off_invocation = invocation "/poweroff";
        rest_invocation = invocation "/rest";
        system = installer_system;
      };
      emulated_form = configuration: {
        configuration = _: configuration;
        passphrase_prompts = [
          "Passphrase: "
          "Enter passphrase for"
        ];
        refusal_reports = [ "No key opens" ];
        firmware_image = null;
        rescue = null;
        refusal_presence = false;
      };
      probe_sequence = _: {
        invocations = [ ];
        success_report = "probe: no systemd process";
      };
      secret_replacement = _: {
        secrets = {
          published = [ ];
          provided = [ ];
        };
        replacement = configuration: configuration;
      };
      installation_flavor = arguments: arguments;
      card_emulator = "/emulator";
      console_error_reports = import ../../console_errors;
      flash_image = _: "/flash";
      test_card = "/card";
      boot_signing = null;
      deploy_rehearsal = {
        access_public_key = "ssh-ed25519 rehearsal";
        gate = arguments: arguments;
      };
    };
  configuration = {
    system = {
      hardware = {
        disks = {
          data = {
            serial = "data-disk";
            bus = "nvme";
          };
          ssd.serial = "system-disk";
          system.serial = "named-like-the-installer";
        };
        firmware.platform.adapter = "uefi";
      };
      startup.bootloader.adapter = "grub_efi";
      storage.pools = {
        system = {
          adapter = "gpt";
          disks = [ "ssd" ];
        };
        data = {
          adapter = "gpt";
          disks = [ "data" ];
        };
      };
    };
    flavors = {
      default_flavor = "desktop";
      desktop = {
        identity.host_name.name = "laptop";
        display.manager.automatic_login = {
          account = "alice";
          session = "hyprland";
        };
      };
    };
  };
  storage_check =
    storage:
    driver_check storage [
      "ahci"
      "nvme"
    ];
  machine_check = storage_check "/storage.json";
  check = machine_check {
    inherit configuration;
    scenario = {
      probes = [ ];
      services = [
        {
          name = "environment";
          ledger = "/run/environment-probe-failures";
          records = [
            {
              invocation = invocation "/switch";
              expectation = "home switched";
              retry_bound = 0;
            }
          ];
        }
      ];
      error_reports = [ "unable to start greeter" ];
    };
  };
  installation = check.machine;
  started_boot = head installation.subsequent_boots;
  roles = map (disk: disk.role) installation.blank_disks;
  serials = map (disk: disk.serial) installation.blank_disks;
  bracket_pattern =
    replaceStrings
      [ "\\[" "\\]" "\\(" "\\)" ]
      [ "[[]" "[]]" "[(]" "[)]" ];
  pattern_presence =
    line: pattern: match ".*(${bracket_pattern pattern}).*" line != null;
  error_presence = line: any (pattern_presence line) started_boot.error_reports;
  prompt_lines = filter (part: part != "") (
    filter builtins.isString (split "\n" (head started_boot.console_inputs).prompt)
  );
  prompt_presence =
    console_line: any (prompt: hasInfix prompt console_line) prompt_lines;
  console_lines = [
    "cymenixos: activated flavor desktop of generation 1"
    "secret_opening: the decryption of the machine opened 23 secrets"
    "secret_publication: 23 secrets of age published below /run/secrets"
    "gpg: no gpg-agent running in this session"
    "[    1.766333] amd_pstate: The CPPC feature is supported but currently disabled by the BIOS."
    "[    1.935469] ima: No TPM chip found, activating TPM-bypass!"
    "- runit: enter stage: /etc/runit/2"
    "[   12.163603] elogind[1957]: New session 1 of user alice."
  ];
  fault_lines = [
    "switch_root: failed to unlink store: Directory not empty"
    "error: service-machine_probe: /nix/store/probe/bin/probe ended with status 1"
  ];
in
[
  {
    name =
      "no blank disk of a check shares its drive with a disk of the installer, even where a disk"
      + " of the machine has the name of the disk of the installer";
    outcome = filter (
      role: builtins.elem role (attrNames installer_system.hardware.disks)
    ) roles;
    expectation = [ ];
  }
  {
    name =
      "the disks of the pool of the boot partitions come first, so the firmware starts the disk"
      + " the bootloader was installed on, and every blank disk retains the serial of its disk";
    outcome = {
      inherit roles serials;
    };
    expectation = {
      roles = [
        "target_ssd"
        "target_data"
        "target_system"
      ];
      serials = [
        "system-disk"
        "data-disk"
        "named-like-the-installer"
      ];
    };
  }
  {
    name =
      "a start of the installed machine ends with the report of its activation, before any probe"
      + " of the desktop, and the probes have their own bound after it";
    outcome = {
      inherit (started_boot) boot_report probe_bound_seconds success_report;
    };
    expectation = {
      boot_report = "cymenixos: activated ";
      probe_bound_seconds = 1800;
      success_report = "probe: no systemd process";
    };
  }
  {
    name =
      "a service of a checked machine waits up to 300 seconds for its dependencies, since the host"
      + " of a check may be under a load a machine never meets";
    outcome =
      installation.generation.configuration.flavors.desktop.startup.init.services.readiness.retry;
    expectation = {
      interval.milliseconds = 100;
      time_bound.milliseconds = 300000;
    };
  }
  {
    name =
      "the passphrase is typed at the prompt of the unlocker and at the prompt of cryptsetup in"
      + " the initramfs alike";
    outcome = map prompt_presence [
      "Passphrase: tsc: Refined TSC clocksource calibration: 4299.997 MHz"
      "Enter passphrase for vault: "
      "rescue # "
    ];
    expectation = [
      true
      true
      false
    ];
  }
  {
    name =
      "the console lines a healthy start prints match no error report, and the lines of a fault"
      + " match one";
    outcome = {
      healthy = filter error_presence console_lines;
      faults = map error_presence fault_lines;
    };
    expectation = {
      healthy = [ ];
      faults = [
        true
        true
      ];
    };
  }
  {
    name =
      "no blank disk of a check has the serial of a disk of the installer, so the installer never"
      + " installs onto its own disk";
    outcome = filter (
      serial:
      builtins.elem serial (
        map (disk: disk.serial) (builtins.attrValues installer_system.hardware.disks)
      )
    ) serials;
    expectation = [ ];
  }
  {
    name =
      "the installed machine starts through what its firmware platform starts, and its scenario"
      + " adds its reports to the same start, never a start of its own";
    outcome = {
      inherit (started_boot) boot_source prerequisite_reports;
      greeter = builtins.elem "unable to start greeter" started_boot.error_reports;
      checks = attrNames check;
    };
    expectation = {
      boot_source = "uefi";
      prerequisite_reports = [ "probe: home switched" ];
      greeter = true;
      checks = [
        "deploy_rehearsal"
        "machine"
      ];
    };
  }
  {
    name =
      "a machine whose disks yield no storage declaration is refused while the check is built,"
      + " never at the installation";
    outcome = {
      refused =
        (tryEval (storage_check null { inherit configuration; }).machine).success;
      declared = (tryEval check.machine).success;
    };
    expectation = {
      refused = false;
      declared = true;
    };
  }
  {
    name =
      "every blank disk is attached to the controller of the bus its disk declares, AHCI where it"
      + " declares none, never a fixed controller";
    outcome = map (disk: disk.controller) installation.blank_disks;
    expectation = [
      "ahci"
      "nvme"
      "ahci"
    ];
  }
  {
    name =
      "a machine whose initramfs contains no driver of the bus of one of its disks is refused while"
      + " the check is built, never at its start";
    outcome =
      (tryEval
        (driver_check "/storage.json" [ "ahci" ] { inherit configuration; }).machine
      ).success;
    expectation = false;
  }
]
