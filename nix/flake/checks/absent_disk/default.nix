{
  core,
  emulation,
  packages,
}:
let
  inherit (builtins) readFile;
  inherit (core) authentication process;
  inherit (packages)
    coreutils
    gnugrep
    lib
    runit
    util-linux
    writeShellApplication
    ;
  inherit (lib) getExe recursiveUpdate;
  zfs_volume = mount_point: {
    filesystem = {
      adapter = "zfs";
      inherit mount_point;
    };
  };
  start_pool = {
    adapter = "gpt";
    disks = [ "start" ];
    partitions = {
      efi = {
        position = 0;
        size = "1G";
        filesystem = {
          adapter = "vfat";
          mount_point = "/efi";
          options = [ "umask=0077" ];
        };
      };
      boot = {
        position = 1;
        filesystem = {
          adapter = "ext4";
          adapters.ext4.uuid = "4b7c1e52-9f3a-4d68-8e21-6a5d0c9b7f13";
          mount_point = "/boot";
        };
      };
    };
  };
  mirror_pool = {
    adapter = "gpt";
    disks = [
      "first"
      "second"
    ];
    partitions.vault = {
      position = 0;
      encryption = true;
      subpool = {
        adapter = "zfs";
        name = "system";
        adapters.zfs.layout = "mirror";
        volumes = {
          nix = zfs_volume "/nix";
          persist = zfs_volume "/persist";
          root.filesystem.adapter = "zfs";
        };
      };
    };
  };
  data_pool = {
    adapter = "gpt";
    disks = [ "data" ];
    partitions.vault = {
      position = 0;
      encryption = true;
      subpool = {
        adapter = "zfs";
        name = "data";
        volumes.files = recursiveUpdate (zfs_volume "/mnt/data") {
          filesystem.owner = "owner";
        };
      };
    };
  };
  archive_pool = {
    adapter = "gpt";
    disks = [ "archive" ];
    partitions.files = {
      position = 0;
      filesystem = {
        adapter = "ext4";
        mount_point = "/mnt/archive";
      };
    };
  };
  system = {
    platform.adapter = "linux";
    users = {
      adapter = "account_database";
      accounts.owner = { };
    };
    hardware = {
      processor.adapter = "amd";
      firmware.platform.adapter = "uefi";
      disks = {
        start.serial = "absent-disk-start";
        first.serial = "absent-disk-first";
        second.serial = "absent-disk-second";
        data.serial = "absent-disk-data";
        archive.serial = "absent-disk-archive";
      };
    };
    startup.bootloader = {
      adapter = "grub_efi";
      adapters.grub_efi = {
        files.mount_point = "/boot";
        efi_system = {
          pool = "start";
          partition = "efi";
        };
      };
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "vault";
        volume = "root";
      };
      disks.adapter = "device";
      pools = {
        start = start_pool;
        system = mirror_pool;
        data = data_pool;
        archive = archive_pool;
      };
      unlocking = {
        adapter = "cryptsetup";
        policy = authentication.factor "phrase";
        factors.phrase = {
          adapter = "passphrase";
          adapters.passphrase.passphrase = ./passphrase.age;
        };
      };
    };
  };
  reader = writeShellApplication {
    name = "reader";
    runtimeInputs = [ coreutils ];
    text = ''
      touch "/run/reader-$(basename "$1")"
      exec sleep infinity
    '';
  };
  reader_service = mount_point: {
    adapter = "shell";
    output = "console";
    handoff = process.invocation (getExe reader) [ mount_point ];
  };
  flavor = recursiveUpdate emulation.console_flavor {
    startup.initramfs = {
      rescue = "shell";
      adapters.cpio.modules.demand = [
        "ahci"
        "sd_mod"
      ];
    };
    services.programs = {
      data_reader = reader_service "/mnt/data";
      archive_reader = reader_service "/mnt/archive";
      data_report = {
        adapter = "shell";
        output = "console";
        handoff = process.invocation (getExe data_report) [ ];
      };
    };
  };
  data_probe = writeShellApplication {
    name = "data-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      runit
      util-linux
    ];
    runtimeEnv.SVDIR = "/run/runit/service";
    text = readFile ./data_probe.sh;
  };
  data_expectation = "the data and its services follow the disks of this start";
  absence_report = "absence: ${data_expectation}";
  data_report = writeShellApplication {
    name = "data-report";
    runtimeInputs = [ coreutils ];
    text = ''
      until findings=$(${getExe data_probe}); do
        ${emulation.report_program} "absence: $findings"
        sleep 1
      done
      ${emulation.report_program} ${lib.escapeShellArg absence_report}
      exec sleep infinity
    '';
  };
  mirror_absence = role: {
    absent_disks = [ role ];
    wait_seconds = 15;
    reports = [ "storage: system.vault starts without the copy on " ];
    error_exemptions = [ ];
    success_report = absence_report;
  };
  data_absence = {
    absent_disks = [
      "data"
      "archive"
    ];
    wait_seconds = 30;
    reports = [
      "storage: the pool data is absent"
      "storage: the pool archive is absent"
      "data_reader does not start: /mnt/data is on the pool data, which is absent"
      "archive_reader does not start: /mnt/archive is on the pool archive, which is absent"
    ];
    error_exemptions = [
      "error: (pool-data|pool-archive): "
      "the machine goes on without it"
      "(data_reader|archive_reader|machine_probe) does not start: "
      "error: run: .*path-presence .* ended with status 1"
    ];
    success_report = absence_report;
  };
  root_absence_report = "error: storage: every copy of system.vault is absent";
  root_absence = {
    absent_disks = [
      "first"
      "second"
    ];
    wait_seconds = 45;
    reports = [ root_absence_report ];
    error_exemptions = [
      root_absence_report
      "error: init: .* ended with status 1"
    ];
    boot_report = root_absence_report;
    console_inputs = [
      {
        prompt = "~ # ";
        text = "echo rescue-$((40 + 2))";
      }
    ];
    success_report = "rescue-42";
  };
  checks = emulation.machine_check {
    configuration = {
      inherit system;
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
    scenario = {
      report_tag = "absent_disk";
      probes = [
        {
          name = "data";
          expectation = data_expectation;
          repetition = true;
          readiness = false;
          invocation = process.invocation (getExe data_probe) [ ];
        }
      ];
      absences = [
        (mirror_absence "second")
        (mirror_absence "first")
        data_absence
        root_absence
      ];
    };
  };
in
checks.machine
