{ core }:
let
  inherit (core) module_system storage;
  identifier = "vault-identifier";
  plaintext_device = {
    path = "PARTUUID=${identifier}";
    step = null;
  };
  opened_device = {
    path = "/dev/mapper/system-vault";
    step = "unlocking system-vault";
  };
  dependencies = encryption: unlocking: {
    pool.devices.vault = plaintext_device;
    pool.partitions = [
      {
        name = "vault";
        inherit identifier;
      }
    ];
    partitions.entries.vault = { inherit encryption; };
    inherit unlocking;
  };
  unlocking = {
    devices.${identifier} = opened_device;
  };
  entries = {
    pool = "system";
    partition = "vault";
  };
  device_implementation = storage.implementation.partition {
    implementation = { device, ... }: { interface = { inherit device; }; };
    key = "system.storage.unlocking";
  };
  pool_implementation = storage.implementation.pool {
    implementation = { node, ... }: { interface = { inherit (node) disks; }; };
    key = "system.hardware.disks.(disk)";
  };
  erring_pool_implementation = storage.implementation.pool {
    implementation = _: {
      interface = { };
      errors = [ declaration_error ];
    };
    key = "system.hardware.disks.(disk)";
  };
  pool_outcome =
    roles:
    pool_implementation {
      node.disks = roles;
      dependencies.disks.entries.first.serial = "S6B0NL0W000001";
    };
  partition_key = "system.storage.pools.(pool).partitions.(partition)";
  root_keys = {
    pool = "system.storage.pools.(pool)";
    partition = partition_key;
    volume = "${partition_key}.subpool.volumes.(volume)";
  };
  root_pools.system.partitions = [
    { name = "boot"; }
    { name = "vault"; }
  ];
  root_subpools."system.vault".devices.root = opened_device;
  root_descriptions =
    root:
    map core.error.description (
      storage.root_errors {
        root = {
          pool = "system";
          volume = null;
        }
        // root;
        pools = root_pools;
        subpools = root_subpools;
        keys = root_keys;
      }
    );
  root_entries = {
    pool = "system";
    partition = "root";
  };
  file_system_adapter = storage.file_system_adapter.partition {
    port.key = "system.storage.pools.(pool).partitions.(partition).filesystem";
    unlocking.key = "system.storage.unlocking";
    storage.key = "system.storage";
    name = "probe";
    declaration.implementation =
      { node, ... }:
      {
        interface = { inherit (node) mount_point; };
        errors = [ declaration_error ];
      };
  };
  file_system_outcome =
    { mount_point, partition }:
    file_system_adapter.implementation {
      node = { inherit mount_point; };
      entries = root_entries;
      dependencies = {
        pool.devices.root = plaintext_device;
        pool.partitions = [
          {
            name = "root";
            identifier = "root-identifier";
          }
        ];
        partitions.entries.root.encryption = "plaintext";
        unlocking = null;
        storage.root = {
          pool = "system";
          inherit partition;
          volume = null;
        };
      };
    };
  declaration_error = module_system.error.mismatch.type {
    path = [
      "adapters"
      "probe"
    ];
    expectation = "a probe";
    finding = "the probe of a case";
  };
  declaration_description =
    "adapters.probe: expected a probe, " + "found the probe of a case";
  file_system_descriptions =
    arguments: map core.error.description (file_system_outcome arguments).errors;
  volume_adapter = storage.file_system_adapter.volume {
    port.key = "${root_keys.volume}.filesystem";
    storage.key = "system.storage";
    name = "probe";
    declaration.implementation =
      { node, device, ... }:
      {
        interface = {
          inherit (node) mount_point;
          inherit device;
        };
      };
  };
  volume_outcome =
    volume:
    volume_adapter.implementation {
      node.mount_point = null;
      entries = {
        pool = "system";
        partition = "vault";
        volume = "root";
      };
      dependencies = {
        subpool.devices.root = opened_device;
        storage.root = {
          pool = "system";
          partition = "vault";
          inherit volume;
        };
      };
    };
in
[
  {
    name = "the ancestors of a path are the directories above it, top down";
    outcome = storage.ancestor_directories "/home/alice/.config/foot";
    expectation = [
      "/home"
      "/home/alice"
      "/home/alice/.config"
    ];
  }
  {
    name = "the ancestors of a path ignore empty components";
    outcome = storage.ancestor_directories "secrets//key/";
    expectation = [ "/secrets" ];
  }
  {
    name = "the root is mounted by the step root";
    outcome = storage.mount_step_name "/";
    expectation = "root";
  }
  {
    name = "every other mount point is mounted by a step named for it";
    outcome = storage.mount_step_name "/persist";
    expectation = "mount /persist";
  }
  {
    name = "a plaintext partition hands its file system the device of its pool";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies "plaintext" null;
    };
    expectation = {
      interface.device = plaintext_device;
    };
  }
  {
    name = "a ciphertext partition hands over the device the unlocking opens";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies "ciphertext" unlocking;
    };
    expectation = {
      interface.device = opened_device;
    };
  }
  {
    name = "a ciphertext partition without an unlocking is an error";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies "ciphertext" null;
    };
    expectation = {
      interface.device = plaintext_device;
      errors = [
        {
          variant = "dependency_absence";
          path = [ ];
          dependency_name = "unlocking";
          key = "system.storage.unlocking";
        }
      ];
      contributions = [ ];
    };
  }
  {
    name = "a volume hands its file system the device its subpool states";
    outcome = storage.implementation.volume ({ device, ... }: device) {
      entries = entries // {
        volume = "rootvol";
      };
      dependencies.subpool.devices.rootvol = opened_device;
    };
    expectation = opened_device;
  }
  {
    name = "a block device without an early step conforms to a block device";
    outcome = module_system.type.errors {
      type = storage.structures.block_device;
      value = {
        path = "PARTUUID=${identifier}";
      };
    };
    expectation = [ ];
  }
  {
    name = "a file system without a mount point conforms to its settings";
    outcome = module_system.type.errors {
      type = storage.structures.file_system.settings;
      value = {
        options = [ "noatime" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a pool whose roles are disks of the machine yields no error";
    outcome = pool_outcome [ "first" ];
    expectation.interface.disks = [ "first" ];
  }
  {
    name = "a role of a pool that no disk states is an error at its position";
    outcome =
      map core.error.description
        (pool_outcome [
          "first"
          "second"
        ]).errors;
    expectation = [
      (
        "disks[1]: collection of port system.hardware.disks.(disk) has no "
        + "entry second"
      )
    ];
  }
  {
    name = "a root on a partition of a pool conforms to the storage";
    outcome = root_descriptions { partition = "boot"; };
    expectation = [ ];
  }
  {
    name = "a root on a volume of a subpool conforms to the storage";
    outcome = root_descriptions {
      partition = "vault";
      volume = "root";
    };
    expectation = [ ];
  }
  {
    name = "a root in a pool the storage lacks is an error at its pool";
    outcome = root_descriptions {
      pool = "data";
      partition = "boot";
    };
    expectation = [
      (
        "root.pool: collection of port system.storage.pools.(pool) has no "
        + "entry data"
      )
    ];
  }
  {
    name = "a root in a partition its pool lacks is an error at its partition";
    outcome = root_descriptions { partition = "home"; };
    expectation = [
      (
        "root.partition: collection of port "
        + "system.storage.pools.(pool).partitions.(partition) has no entry "
        + "home"
      )
    ];
  }
  {
    name = "a root on a partition with a subpool names a volume";
    outcome = root_descriptions { partition = "vault"; };
    expectation = [
      "root.volume: partition vault has a subpool, root names no volume"
    ];
  }
  {
    name = "a root on a volume of a partition without a subpool is an error";
    outcome = root_descriptions {
      partition = "boot";
      volume = "root";
    };
    expectation = [
      "root.volume: partition boot has no subpool, root names volume root"
    ];
  }
  {
    name = "a root on a volume the subpool lacks is an error at its volume";
    outcome = root_descriptions {
      partition = "vault";
      volume = "home";
    };
    expectation = [
      (
        "root.volume: collection of port "
        + "system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume) "
        + "has no entry home"
      )
    ];
  }
  {
    name = "the file system of the root mounts at / without a mount point";
    outcome =
      (file_system_outcome {
        mount_point = null;
        partition = "root";
      }).interface;
    expectation.mount_point = "/";
  }
  {
    name = "a file system beside the root keeps its own mount point";
    outcome =
      (file_system_outcome {
        mount_point = "/home";
        partition = "data";
      }).interface;
    expectation.mount_point = "/home";
  }
  {
    name = "the file system of the root that states a mount point is an error";
    outcome = file_system_descriptions {
      mount_point = "/home";
      partition = "root";
    };
    expectation = [
      "mount_point: root of system.storage takes no mount point"
      declaration_description
    ];
  }
  {
    name = "a file system beside the root at / is an error without contributions";
    outcome =
      let
        root_outcome = file_system_outcome {
          mount_point = "/";
          partition = "data";
        };
      in
      {
        descriptions = map core.error.description root_outcome.errors;
        inherit (root_outcome) contributions;
      };
    expectation = {
      descriptions = [
        "mount_point: mount point / belongs to the root of system.storage"
        declaration_description
      ];
      contributions = [ ];
    };
  }
  {
    name = "the file system of a volume the storage names is the root";
    outcome = (volume_outcome "root").interface;
    expectation = {
      mount_point = "/";
      device = opened_device;
    };
  }
  {
    name = "the file system of a volume beside the root mounts nowhere";
    outcome = (volume_outcome "home").interface.mount_point;
    expectation = null;
  }
  {
    name = "a root names its pool and its partition, and maybe a volume";
    outcome = module_system.filling {
      type = storage.structures.root;
      value = {
        pool = "system";
        partition = "root";
      };
    };
    expectation = {
      pool = "system";
      partition = "root";
      volume = null;
    };
  }
  {
    name = "a root without its partition misses a field";
    outcome = map (entry: entry.variant) (
      module_system.type.errors {
        type = storage.structures.root;
        value.pool = "system";
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a file system states the mount point of every subvolume";
    outcome = map (entry: entry.variant) (
      module_system.type.errors {
        type = storage.structures.file_system.interface;
        value = {
          format = "btrfs";
          device = opened_device.path;
          subvolumes.root = { };
        };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a pool keeps the errors of its implementation beside its own";
    outcome =
      map core.error.description
        (erring_pool_implementation {
          node.disks = [ "second" ];
          dependencies.disks.entries.first.serial = "S6B0NL0W000001";
        }).errors;
    expectation = [
      (
        "disks[0]: collection of port system.hardware.disks.(disk) has no "
        + "entry second"
      )
      declaration_description
    ];
  }
  {
    name = "an encrypted partition is found by its identifier unless it states its label";
    outcome = {
      default =
        (module_system.filling {
          type = storage.structures.encrypted_partition;
          value = {
            pool = "system";
            partition = "luks";
            inherit identifier;
          };
        }).reference;
      other = map (stated_error: stated_error.variant) (
        module_system.type.errors {
          type = storage.structures.encrypted_partition;
          value = {
            pool = "system";
            partition = "luks";
            inherit identifier;
            reference = "serial";
          };
        }
      );
    };
    expectation = {
      default = "identifier";
      other = [ "type_mismatch" ];
    };
  }
]
