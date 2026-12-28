{ cymenixos, ... }:
let
  inherit (builtins) hashString head substring;
  ports = {
    system = {
      hardware.disks.key = "system.hardware.disks.(disk)";
      storage.pools = {
        key = "system.storage.pools.(pool)";
        dependencies = { };
      };
    };
    flavors.startup.initramfs = {
      key = "flavors.(flavor).startup.initramfs";
      dependencies = { };
    };
  };
  iso9660 = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  root = {
    position = 2;
    size = null;
    encryption = false;
  };
  state = root // {
    position = 1;
  };
  outcome =
    {
      roles ? [ "system" ],
      partitions ? {
        inherit root state;
      },
    }:
    iso9660.implementation {
      node.disks = roles;
      entries.pool = "live";
      dependencies = {
        disks.entries.system.serial = "cymenixos-medium";
        partitions.entries = partitions;
      };
    };
  pair = outcome { };
  digest = hashString "sha256" "cymenixos pool live";
  identifier = "cymenixos-${substring 0 16 digest}";
  medium_work = head pair.interface.realization.early;
  medium_block_device = head medium_work.phases.block_device;
  medium_invocation = head medium_block_device.invocations;
  descriptions =
    arguments: map cymenixos.error.description (outcome arguments).errors;
  ciphertext_arguments.partitions.root = root // {
    encryption = true;
  };
in
[
  {
    name = "an iso9660 belongs to the pools and reaches the initramfs";
    outcome = {
      port = iso9660.port.key;
      inherit (iso9660) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "iso9660";
      realizations = [ "early" ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "the pool is found by the volume identifier of its disc";
    outcome = pair.interface.identifier;
    expectation = identifier;
  }
  {
    name = "the pool states the optical disc as its medium";
    outcome = pair.interface.medium;
    expectation = "optical_disc";
  }
  {
    name = "every partition is a file below partitions in the order of its position";
    outcome = pair.interface.partitions;
    expectation = [
      {
        name = "state";
        identifier = "partitions/state";
        position = 1;
        size = null;
      }
      {
        name = "root";
        identifier = "partitions/root";
        position = 2;
        size = null;
      }
    ];
  }
  {
    name = "the device of a partition is its file on the mounted disc";
    outcome = pair.interface.devices.root;
    expectation.path = "/media/live/partitions/root";
  }
  {
    name =
      "the initramfs mounts the disc by its identifier "
      + "as the presence of the location of the pool";
    outcome = {
      inherit (medium_block_device) location stage;
      inherit (medium_invocation) arguments;
      modules = medium_work.modules.start;
    };
    expectation = {
      location = [ "live" ];
      stage = "presence";
      arguments = map cymenixos.process.argument.text [
        "--mkdir"
        "--types"
        "iso9660"
        "--options"
        "ro"
        "LABEL=${identifier}"
        "/media/live"
      ];
      modules = [
        "sr_mod"
        "isofs"
      ];
    };
  }
  {
    name = "the mount of the disc is retried while its drive is not there";
    outcome = medium_invocation.retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a ciphertext partition on an optical disc is an error";
    outcome = {
      errors = descriptions ciphertext_arguments;
      inherit ((outcome ciphertext_arguments).interface.realization) early;
    };
    expectation = {
      errors = [
        (
          "the configuration: expected a partition the optical disc retains "
          + "in plaintext, found the ciphertext partition root"
        )
      ];
      early = [ ];
    };
  }
  {
    name = "a role of the pool that no disk of the machine states is an error";
    outcome = descriptions {
      roles = [
        "system"
        "data"
      ];
    };
    expectation = [
      (
        "disks[1]: collection of port system.hardware.disks.(disk) has no "
        + "entry data"
      )
    ];
  }
]
