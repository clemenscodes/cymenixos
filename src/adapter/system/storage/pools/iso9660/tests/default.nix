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
    purpose = "data";
    encryption = "plaintext";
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
  contribution = head pair.contributions;
  medium_step = head contribution.value.steps.block_device;
  descriptions =
    arguments: map cymenixos.error.description (outcome arguments).errors;
  ciphertext_arguments.partitions.root = root // {
    encryption = "ciphertext";
  };
in
[
  {
    name = "an iso9660 belongs to the pools and reaches the initramfs";
    outcome = {
      port = iso9660.port.key;
      inherit (iso9660) name;
      receivers = map (receiver: receiver.key) iso9660.receivers;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "iso9660";
      receivers = [ "flavors.(flavor).startup.initramfs" ];
    };
  }
  {
    name = "the pool is found by the volume identifier of its disc";
    outcome = pair.interface.identifier;
    expectation = identifier;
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
        purpose = "data";
      }
      {
        name = "root";
        identifier = "partitions/root";
        position = 2;
        size = null;
        purpose = "data";
      }
    ];
  }
  {
    name = "the device of a partition is its file on the mounted disc";
    outcome = pair.interface.devices.root;
    expectation = {
      path = "/media/live/partitions/root";
      step = "medium live";
    };
  }
  {
    name = "the initramfs mounts the disc by its identifier once devices are ready";
    outcome = {
      inherit (medium_step) name predecessors;
      inherit (medium_step.invocation) arguments;
      modules = contribution.value.modules.start;
      receiver = contribution.receiver.key;
    };
    expectation = {
      name = "medium live";
      predecessors = [ "device_preparation" ];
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
      receiver = "flavors.(flavor).startup.initramfs";
    };
  }
  {
    name = "the mount of the disc is retried while its drive is not there";
    outcome = medium_step.retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a ciphertext partition on an optical disc is an error";
    outcome = {
      errors = descriptions ciphertext_arguments;
      inherit (outcome ciphertext_arguments) contributions;
    };
    expectation = {
      errors = [
        (
          "the configuration: expected a partition the optical disc keeps "
          + "in plaintext, found the ciphertext partition root"
        )
      ];
      contributions = [ ];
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
