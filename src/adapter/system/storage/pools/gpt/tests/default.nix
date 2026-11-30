{ core }:
let
  partition_identifier = import ../identifier;
  ports.system.hardware.disks.key = "system.hardware.disks.(disk)";
  ports.system.storage = {
    pools = {
      key = "system.storage.pools.(pool)";
      dependencies = { };
    };
    unlocking = {
      key = "system.storage.unlocking";
      dependencies = { };
    };
  };
  lib.optional = condition: element: if condition then [ element ] else [ ];
  gpt = import ../. {
    inherit core ports;
    packages = { inherit lib; };
  };
  identifier =
    partition:
    partition_identifier {
      pool = "system";
      inherit partition;
    };
  plaintext = {
    position = 1;
    size = null;
    purpose = "data";
    encryption = "plaintext";
  };
  ciphertext = {
    position = 2;
    size = "100G";
    purpose = "data";
    encryption = "ciphertext";
  };
  outcome =
    partitions:
    gpt.implementation {
      node.disks = [ "system" ];
      entries.pool = "system";
      dependencies = {
        disks.entries.system.serial = "S6B0NL0W000001";
        partitions.entries = partitions;
      };
    };
  stranger_outcome = gpt.implementation {
    node.disks = [
      "system"
      "data"
    ];
    entries.pool = "system";
    dependencies = {
      disks.entries.system.serial = "S6B0NL0W000001";
      partitions.entries.root = plaintext;
    };
  };
  contribution_record = contribution: {
    receiver = contribution.receiver.key;
    inherit (contribution) value;
  };
  encrypted_pair = outcome {
    vault = ciphertext;
    root = plaintext;
  };
in
[
  {
    name = "a gpt belongs to the pools and reaches the unlocking";
    outcome = {
      port = gpt.port.key;
      inherit (gpt) name;
      receivers = map (receiver: receiver.key) gpt.receivers;
    };
    expectation = {
      port = "system.storage.pools.(pool)";
      name = "gpt";
      receivers = [ "system.storage.unlocking" ];
    };
  }
  {
    name = "the partitions of a pool follow the order of their positions";
    outcome = map (record: record.name) encrypted_pair.interface.partitions;
    expectation = [
      "root"
      "vault"
    ];
  }
  {
    name = "a partition record states its position, size, purpose and identifier";
    outcome = (outcome { root = plaintext; }).interface.partitions;
    expectation = [
      {
        name = "root";
        identifier = identifier "root";
        position = 1;
        size = null;
        purpose = "data";
      }
    ];
  }
  {
    name = "the pool keeps its disks in the interface";
    outcome = encrypted_pair.interface.disks;
    expectation = [ "system" ];
  }
  {
    name = "every partition is a device found by its identifier";
    outcome = encrypted_pair.interface.devices;
    expectation = {
      root = {
        path = "PARTUUID=${identifier "root"}";
        step = null;
      };
      vault = {
        path = "PARTUUID=${identifier "vault"}";
        step = null;
      };
    };
  }
  {
    name = "a role of the pool that no disk of the machine states is an error";
    outcome = {
      errors = map core.error.description stranger_outcome.errors;
      inherit (stranger_outcome) contributions;
    };
    expectation = {
      errors = [
        (
          "disks[1]: the collection of the port system.hardware.disks.(disk) "
          + "has no entry data"
        )
      ];
      contributions = [ ];
    };
  }
  {
    name = "a pool of plaintext partitions contributes nothing";
    outcome = (outcome { root = plaintext; }).contributions;
    expectation = [ ];
  }
  {
    name = "the ciphertext partitions alone reach the unlocking";
    outcome = map contribution_record encrypted_pair.contributions;
    expectation = [
      {
        receiver = "system.storage.unlocking";
        value.partitions = [
          {
            pool = "system";
            partition = "vault";
            identifier = identifier "vault";
          }
        ];
      }
    ];
  }
]
