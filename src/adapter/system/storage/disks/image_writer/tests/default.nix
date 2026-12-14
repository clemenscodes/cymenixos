{ cymenixos, ... }:
let
  image_writer = cymenixos.tree.families."system/storage/disks/image_writer";
  variant = error: error.variant;
  partition = {
    name = "root";
    position = 1;
    identifier = "5f39a1fb";
  };
  pool = {
    disks = [ "first" ];
    partitions = [ partition ];
  };
  file_system.format = "ext4";
  root_dependencies =
    {
      root_partition ? "root",
      root_volume ? null,
    }:
    {
      storage.root = {
        pool = "system";
        partition = root_partition;
        volume = root_volume;
      };
      pools.system = pool;
      partition_file_systems."system.root" = file_system;
      volume_file_systems = { };
      subpools = { };
      unlocking = null;
    };
  stated_root = image_writer.root (root_dependencies { });
  format_error = cymenixos.error.mismatch.type {
    path = [ "adapter" ];
    expectation = "a root of the format of the writer";
    finding = "ext4";
  };
  medium_error = cymenixos.error.absence.installation {
    path = [ ];
    medium_name = "optical_disc";
  };
  root_errors =
    root: format_errors:
    map variant (
      image_writer.errors {
        stated_root = root;
        inherit format_errors;
        container_errors =
          if root.volume == null then [ ] else [ (image_writer.volume_error root) ];
        medium_errors = [ medium_error ];
      }
    );
  diskless_root = stated_root // {
    pool = pool // {
      disks = [ ];
    };
  };
  bare_root = stated_root // {
    file_system = null;
  };
  volume_root = image_writer.root (root_dependencies {
    root_volume = "home";
  });
  encrypted_root = image_writer.root (
    root_dependencies { }
    // {
      unlocking = {
        devices."system.root" = [ { path = "/dev/mapper/system-root"; } ];
        writer.program = "/luks-writer";
      };
    }
  );
  absent_root = image_writer.root (root_dependencies {
    root_partition = "vault";
  });
in
[
  {
    name = "the root is the file system of its partition in its pool";
    outcome = {
      inherit (stated_root)
        pool_name
        partition_name
        partition_presence
        file_system
        ;
    };
    expectation = {
      pool_name = "system";
      partition_name = "root";
      partition_presence = true;
      inherit file_system;
    };
  }
  {
    name = "an encrypted root partition states the writer of its unlocking";
    outcome = {
      inherit (encrypted_root) encryption subpool;
      plain = stated_root.encryption;
    };
    expectation = {
      encryption.writer.program = "/luks-writer";
      subpool = null;
      plain = null;
    };
  }
  {
    name = "a root in a partition its pool lacks leaves its errors to the storage";
    outcome = root_errors absent_root [ format_error ];
    expectation = [ ];
  }
  {
    name = "the errors of the containers of the root come before every other error";
    outcome = root_errors volume_root [ format_error ];
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a root partition without a file system is a file system absence";
    outcome = root_errors bare_root [ format_error ];
    expectation = [ "file_system_absence" ];
  }
  {
    name = "the errors of the format come before the errors of the medium";
    outcome = root_errors diskless_root [ format_error ];
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a pool of the root without a disk comes before the errors of the medium";
    outcome = root_errors diskless_root [ ];
    expectation = [
      "disk_absence"
      "installation_absence"
    ];
  }
  {
    name = "the disk is the first disk of the pool of the root with its file and medium";
    outcome = image_writer.disk {
      inherit stated_root;
      disks.entries.first.serial = "S6B0NL0W000001";
      file = "disk.raw";
      medium = "fixed_disk";
    };
    expectation = {
      role = "first";
      serial = "S6B0NL0W000001";
      file = "disk.raw";
      medium = "fixed_disk";
    };
  }
]
