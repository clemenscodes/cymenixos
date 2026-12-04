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
    encryption = "plaintext";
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
      encryption = "ciphertext";
    };
  };
in
[
  {
    name = "a memory belongs to the pools and contributes to no port";
    outcome = {
      port = memory.port.key;
      inherit (memory) name receivers;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "memory";
      receivers = [ ];
    };
  }
  {
    name = "every partition is a file of the initramfs that exists from its start";
    outcome = pair.interface.devices;
    expectation.root = {
      path = "/memory/live/partitions/root";
      step = null;
    };
  }
  {
    name = "the pool is found below the memory by its name";
    outcome = {
      inherit (pair.interface) identifier table;
    };
    expectation = {
      identifier = "/memory/live";
      table = "memory";
    };
  }
  {
    name = "a ciphertext partition is an error, since no factor opens it";
    outcome = map cymenixos.error.description ciphertext_pair.errors;
    expectation = [
      (
        "the configuration: expected a partition the memory keeps "
        + "in plaintext, found the ciphertext partition root"
      )
    ];
  }
]
