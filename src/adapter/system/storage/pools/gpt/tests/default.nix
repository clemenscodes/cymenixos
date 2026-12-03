{ cymenixos, ... }:
let
  inherit (builtins) head;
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
    cymenixos = cymenixos // {
      inherit ports;
      packages = { inherit lib; };
    };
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
  referenced_outcome =
    partition_reference: partitions:
    gpt.implementation {
      settings = { inherit partition_reference; };
      node.disks = [ "system" ];
      entries.pool = "system";
      dependencies = {
        disks.entries.system.serial = "S6B0NL0W000001";
        partitions.entries = partitions;
      };
    };
  outcome = referenced_outcome "identifier";
  label_outcome = referenced_outcome "label" { inherit ciphertext; };
  label_pair = gpt.implementation {
    settings.partition_reference = "label";
    node.disks = [
      "system"
      "data"
    ];
    entries.pool = "system";
    dependencies = {
      disks.entries = {
        system.serial = "S6B0NL0W000001";
        data.serial = "S6B0NL0W000002";
      };
      partitions.entries.root = plaintext;
    };
  };
  stranger_outcome = gpt.implementation {
    settings.partition_reference = "identifier";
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
      errors = map cymenixos.error.description stranger_outcome.errors;
      inherit (stranger_outcome) contributions;
    };
    expectation = {
      errors = [
        (
          "disks[1]: collection of port system.hardware.disks.(disk) has no "
          + "entry data"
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
            reference = "identifier";
          }
        ];
      }
    ];
  }
  {
    name = "a pool that refers to its partitions by label finds them by their names";
    outcome = {
      device = label_outcome.interface.devices.ciphertext.path;
      inherit (head (head label_outcome.contributions).value.partitions) reference;
    };
    expectation = {
      device = "PARTLABEL=ciphertext";
      reference = "label";
    };
  }
  {
    name = "a reference by label on a pool of several disks is a type mismatch";
    outcome = map (stated_error: stated_error.variant) label_pair.errors;
    expectation = [ "type_mismatch" ];
  }
]
