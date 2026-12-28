{ cymenixos, ... }:
let
  ports = {
    system = {
      hardware.disks.key = "system.hardware.disks.(disk)";
      storage.pools = {
        key = "system.storage.pools.(pool)";
        dependencies = { };
      };
    };
  };
  memory = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  root = {
    position = 1;
    size = null;
    encryption = false;
  };
  outcome =
    partitions:
    memory.implementation {
      node.disks = [ "system" ];
      entries.pool = "live";
      dependencies = {
        disks.entries.system.serial = "cymenixos-memory";
        partitions.entries = partitions;
      };
    };
  pair = outcome { inherit root; };
  ciphertext_pair = outcome {
    root = root // {
      encryption = true;
    };
  };
in
[
  {
    name = "a memory belongs to the pools and offers to no port";
    outcome = {
      port = memory.port.key;
      inherit (memory) name realizations;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "memory";
      realizations = [ ];
    };
  }
  {
    name = "every partition is a file of the initramfs that exists from its start";
    outcome = pair.interface.devices;
    expectation.root.path = "/memory/live/partitions/root";
  }
  {
    name = "the pool states the memory archive as its medium";
    outcome = pair.interface.medium;
    expectation = "memory_archive";
  }
  {
    name = "the pool is found below the memory by its name and states no boot layout";
    outcome = {
      inherit (pair.interface) identifier;
      boot_presence = pair.interface ? boot;
    };
    expectation = {
      identifier = "/memory/live";
      boot_presence = false;
    };
  }
  {
    name = "a ciphertext partition is an error, since no factor opens it";
    outcome = map cymenixos.error.description ciphertext_pair.errors;
    expectation = [
      (
        "the configuration: expected a partition the memory retains "
        + "in plaintext, found the ciphertext partition root"
      )
    ];
  }
]
