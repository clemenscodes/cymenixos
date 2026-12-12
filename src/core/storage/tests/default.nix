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
    firmware_drivers = null;
  };
  dependencies = encryption: {
    pool.devices.vault = plaintext_device;
    partitions.entries.vault = { inherit encryption; };
  };
  entries = {
    pool = "system";
    partition = "vault";
  };
  device_implementation = storage.implementation.partition (
    { device, ... }: { interface = { inherit device; }; }
  );
  path_step = entry: name: { inherit entry name; };
  volume_path =
    names:
    [
      (path_step "pool" "system")
      (path_step "partition" "disk")
    ]
    ++ map (path_step "volume") names;
  volume_device = name: {
    path = "/dev/mapper/group-${name}";
    step = "subpool system.disk";
  };
  volume_record = encryption: {
    inherit encryption;
    growth = null;
  };
  volume_outcome_device =
    { names, encryption }:
    storage.implementation.volume ({ device, ... }: device) {
      entries.volume = builtins.elemAt names (builtins.length names - 1);
      entry_path = volume_path names;
      dependencies = {
        subpool.devices.root = volume_device "root";
        volumes.entries.root = volume_record encryption;
      };
    };
  unlocking_port.key = "system.storage.unlocking";
  subpool_implementation = storage.implementation.subpool {
    unlocking = unlocking_port;
    implementation =
      {
        device_step,
        step_name,
        node,
        ...
      }:
      {
        interface = {
          inherit device_step step_name;
          inherit (node) volume_kind;
          devices.vault = volume_device "vault";
        };
      };
  };
  subpool_outcome =
    {
      names,
      encryption,
      volume_kind ? "block_device",
      volumes ? { },
    }:
    subpool_implementation {
      node = { inherit volume_kind; };
      entry_path = volume_path (builtins.tail (builtins.tail names));
      dependencies = {
        pool.devices.disk = plaintext_device;
        partitions.entries.disk = { inherit encryption; };
        volumes.entries = volumes;
      };
    };
  nested_subpool_device =
    enclosing:
    let
      implementation = storage.implementation.subpool {
        unlocking = unlocking_port;
        implementation =
          { device, ... }:
          {
            interface = {
              inherit device;
              volume_kind = "block_device";
              devices = { };
            };
          };
      };
      outcome = implementation {
        node = { };
        entries.volume = "root";
        entry_path = volume_path [
          "vault"
          "root"
        ];
        dependencies = {
          pool.devices.disk = plaintext_device;
          partitions.entries.disk.encryption = "plaintext";
          volumes.entries = { };
          inherit enclosing;
        };
      };
    in
    outcome.interface.device;
  enclosing_subpool = encryption: {
    devices.root = volume_device "root";
    volume_settings.root = volume_record encryption;
  };
  subpool_steps =
    arguments:
    let
      inherit (subpool_outcome arguments) interface;
    in
    {
      inherit (interface) device_step step_name;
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
  pool_dependencies.disks.entries.first.serial = "S6B0NL0W000001";
  pool_outcome =
    roles:
    pool_implementation {
      node.disks = roles;
      entries.pool = "system";
      dependencies = pool_dependencies;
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
    { name = "disk"; }
  ];
  root_subpools = {
    "system.vault".devices.root = opened_device;
    "system.disk".devices.vault = opened_device;
    "system.disk.vault".devices = {
      root = opened_device;
      nix = opened_device;
    };
    "system.disk.vault.nix".devices.root = opened_device;
  };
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
        partitions.entries.root.encryption = "plaintext";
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
  growth_fake = {
    receivers = [ { key = "system.startup.bootloader"; } ];
    contributions = chain: [ chain ];
  };
  volume_adapter = storage.file_system_adapter.volume {
    port.key = "${root_keys.volume}.filesystem";
    storage.key = "system.storage";
    name = "probe";
    growth = growth_fake;
    declaration.implementation =
      { node, device, ... }:
      {
        interface = {
          inherit (node) mount_point;
          inherit device;
          installation.growth = "/ext4-growth";
        };
      };
  };
  growth_rule = {
    reserve = "1G";
    step = "2G";
    limit = null;
  };
  volume_arguments =
    {
      volume,
      encryption ? "plaintext",
      growth ? null,
      volume_growth ? "/lvm-volume-extension",
      unlocking ? null,
    }:
    {
      node.mount_point = null;
      entries = {
        pool = "system";
        partition = "vault";
        volume = "root";
      };
      entry_path = [
        (path_step "pool" "system")
        (path_step "partition" "vault")
        (path_step "volume" "root")
      ];
      dependencies = {
        subpool = {
          devices.root = volume_device "root";
          volume_kind = "block_device";
          installation.volumes.root.growth = volume_growth;
        };
        volumes.entries.root = { inherit encryption growth; };
        inherit unlocking;
        storage.root = {
          pool = "system";
          partition = "vault";
          inherit volume;
        };
      };
    };
  volume_outcome =
    volume:
    volume_adapter.implementation (volume_arguments {
      inherit volume;
    });
  growth_outcome =
    arguments:
    volume_adapter.implementation (
      volume_arguments ({ volume = "home"; } // arguments)
    );
  inherit (builtins) match;
  error_variant = entry: entry.variant;
  error_description = core.error.description;
  size_record = name: size: {
    inherit name size;
    ownership = "system";
  };
  system_type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
  bios_type = "21686148-6449-6e6f-744e-656564454649";
  data_type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
  type_record = name: type: { inherit name type; };
  boot_arguments =
    {
      partitions,
      installation,
      formats ? [ ],
      pool_compatibilities ? { },
      boot_format ? "ext4",
      table ? "gpt",
    }:
    {
      pools.system = {
        inherit table;
        partitions = builtins.attrValues (builtins.mapAttrs type_record partitions);
      };
      bootloader = {
        installation = {
          disk = null;
          efi_system = null;
        }
        // installation;
        inherit formats pool_compatibilities;
        files.mount_point = "/boot";
      };
      file_systems = [
        {
          format = boot_format;
          mount_point = "/boot";
        }
      ];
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
    name = "a mount follows the mount of every mount point above it in the same plan";
    outcome = storage.mount_order [
      {
        name = "mount /boot/efi";
        predecessors = [ "activation" ];
      }
      {
        name = "mount /boot";
        predecessors = [ "activation" ];
      }
      {
        name = "mount /boot/efi/keys";
        predecessors = [ "mount /boot/efi" ];
      }
      { name = "swap /boot/efi"; }
    ];
    expectation = [
      {
        name = "mount /boot/efi";
        predecessors = [
          "activation"
          "mount /boot"
        ];
      }
      {
        name = "mount /boot";
        predecessors = [ "activation" ];
      }
      {
        name = "mount /boot/efi/keys";
        predecessors = [
          "mount /boot/efi"
          "mount /boot"
        ];
      }
      { name = "swap /boot/efi"; }
    ];
  }
  {
    name = "a mount below no other mount of the plan keeps its predecessors";
    outcome = storage.mount_order [
      {
        name = "mount /boot/efi";
        predecessors = [ "activation" ];
      }
    ];
    expectation = [
      {
        name = "mount /boot/efi";
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "a copy of a place on a further disk has a name no volume below the place shares";
    outcome = {
      copy = storage.copy_mapper_name [
        "system"
        "disk"
      ] "second";
      volume = storage.mapper_name [
        "system"
        "disk"
        "second"
      ];
    };
    expectation = {
      copy = "system-disk--second";
      volume = "system-disk-second";
    };
  }
  {
    name = "a plaintext partition hands its file system the device of its pool";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies "plaintext";
    };
    expectation = {
      interface.device = plaintext_device;
    };
  }
  {
    name = "a ciphertext partition hands over the device the unlocking opens";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies "ciphertext";
    };
    expectation = {
      interface.device = opened_device;
    };
  }
  {
    name = "a plaintext volume hands its file system the device its subpool states";
    outcome = volume_outcome_device {
      names = [ "root" ];
      encryption = "plaintext";
    };
    expectation = volume_device "root";
  }
  {
    name = "a ciphertext volume at any depth hands over the device its place opens";
    outcome = volume_outcome_device {
      names = [
        "vault"
        "root"
      ];
      encryption = "ciphertext";
    };
    expectation = {
      path = "/dev/mapper/system-disk-vault-root";
      step = "unlocking system-disk-vault-root";
      firmware_drivers = null;
    };
  }
  {
    name =
      "a subpool of a volume receives the container device of that volume, "
      + "from the subpool that encloses it";
    outcome = {
      plaintext = nested_subpool_device (enclosing_subpool "plaintext");
      ciphertext = nested_subpool_device (enclosing_subpool "ciphertext");
      unenclosed = nested_subpool_device null;
    };
    expectation = {
      plaintext = volume_device "root";
      ciphertext = {
        path = "/dev/mapper/system-disk-vault-root";
        step = "unlocking system-disk-vault-root";
        firmware_drivers = null;
      };
      unenclosed = null;
    };
  }
  {
    name = "a subpool of a plaintext partition follows the device of its pool";
    outcome = subpool_steps {
      names = [
        "system"
        "disk"
      ];
      encryption = "plaintext";
    };
    expectation = {
      device_step = null;
      step_name = "subpool system.disk";
    };
  }
  {
    name = "a subpool of a ciphertext partition follows the step that opens it";
    outcome = subpool_steps {
      names = [
        "system"
        "disk"
      ];
      encryption = "ciphertext";
    };
    expectation = {
      device_step = "unlocking system-disk";
      step_name = "subpool system.disk";
    };
  }
  {
    name = "a subpool of a volume at any depth follows the step of that volume";
    outcome = subpool_steps {
      names = [
        "system"
        "disk"
        "vault"
        "inner"
      ];
      encryption = "plaintext";
    };
    expectation = {
      device_step = "volume system.disk.vault.inner";
      step_name = "subpool system.disk.vault.inner";
    };
  }
  {
    name = "a subpool hands every ciphertext volume to the unlocking, keyed by its place";
    outcome =
      (subpool_outcome {
        names = [
          "system"
          "disk"
        ];
        encryption = "plaintext";
        volumes.vault = volume_record "ciphertext";
      }).contributions;
    expectation = [
      {
        module_system_variant = "contribution";
        receiver = unlocking_port;
        value.places = [
          {
            place = [
              "system"
              "disk"
              "vault"
            ];
            copies = [ { device = volume_device "vault"; } ];
          }
        ];
      }
    ];
  }
  {
    name = "a subpool of datasets refuses a ciphertext volume and a rule of growth";
    outcome =
      let
        outcome = subpool_outcome {
          names = [
            "system"
            "disk"
          ];
          encryption = "plaintext";
          volume_kind = "dataset";
          volumes = {
            vault = volume_record "ciphertext";
            home = {
              encryption = "plaintext";
              growth = growth_rule;
            };
          };
        };
      in
      {
        descriptions = map core.error.description outcome.errors;
        inherit (outcome) contributions;
      };
    expectation = {
      descriptions = [
        (
          "volumes.vault.encryption: expected plaintext, since a dataset is "
          + "no block device, found ciphertext"
        )
        (
          "volumes.home.growth: expected no growth, since a dataset shares "
          + "its subpool, found a rule of growth"
        )
      ];
      contributions = [ ];
    };
  }
  {
    name = "a subpool states the settings of its volumes for the storage";
    outcome =
      (subpool_outcome {
        names = [
          "system"
          "disk"
        ];
        encryption = "plaintext";
        volumes.vault = volume_record "ciphertext";
      }).interface.volume_settings;
    expectation.vault = volume_record "ciphertext";
  }
  {
    name = "the label of a file system is its partition, or the path of its volume";
    outcome = map storage.file_system_label [
      {
        entries.partition = "boot";
        entry_path = volume_path [ ];
      }
      {
        entries.partition = "disk";
        entry_path = volume_path [ "files" ];
      }
      {
        entries.partition = "disk";
        entry_path = volume_path [
          "vault"
          "root"
        ];
      }
    ];
    expectation = [
      "boot"
      "files"
      "vault-root"
    ];
  }
  {
    name = "a chain of growth runs the volume, its opening and the layer above in order";
    outcome = storage.growth_chain {
      rule = growth_rule // {
        limit = "16G";
      };
      volume = {
        tool = "/lvm-volume-extension";
        device = "/dev/mapper/system-vault";
      };
      opening = {
        tool = "/luks-growth";
        mapper_name = "system-disk-vault";
      };
      top = {
        tool = "/zfs-growth";
        arguments = [ "/dev/mapper/system-disk-vault" ];
      };
    };
    expectation = [
      {
        tool = "/lvm-volume-extension";
        arguments = [
          "/dev/mapper/system-vault"
          "2G"
          "16G"
        ];
      }
      {
        tool = "/luks-growth";
        arguments = [ "system-disk-vault" ];
      }
      {
        tool = "/zfs-growth";
        arguments = [ "/dev/mapper/system-disk-vault" ];
      }
    ];
  }
  {
    name = "a volume without a limit grows until its group is full";
    outcome = growth_outcome { growth = growth_rule; };
    expectation = {
      interface = {
        mount_point = null;
        device = volume_device "root";
        installation.growth = "/ext4-growth";
      };
      contributions = [
        {
          name = "system-vault-root";
          layers = [
            {
              tool = "/lvm-volume-extension";
              arguments = [
                "/dev/mapper/group-root"
                "2G"
              ];
            }
            {
              tool = "/ext4-growth";
              arguments = [ "/dev/mapper/group-root" ];
            }
          ];
          sources = [ "/dev/mapper/group-root" ];
          reserve = "1G";
          measure.device = "/dev/mapper/group-root";
        }
      ];
    };
  }
  {
    name = "the growth of a ciphertext volume grows its opening before its file system";
    outcome =
      map (layer: layer.tool)
        (builtins.head
          (growth_outcome {
            growth = growth_rule;
            encryption = "ciphertext";
            unlocking.installation.growth = "/luks-growth";
          }).contributions
        ).layers;
    expectation = [
      "/lvm-volume-extension"
      "/luks-growth"
      "/ext4-growth"
    ];
  }
  {
    name = "a rule of growth on a volume its subpool cannot grow is an error";
    outcome =
      map core.error.description
        (growth_outcome {
          growth = growth_rule;
          volume_growth = null;
        }).errors;
    expectation = [
      (
        "the configuration: expected a subpool that grows the volume, "
        + "found the rule of growth of the volume root"
      )
    ];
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
    outcome =
      let
        outcome = pool_outcome [ "first" ];
      in
      {
        inherit (outcome.interface) disks;
        errors = outcome.errors or [ ];
      };
    expectation = {
      disks = [ "first" ];
      errors = [ ];
    };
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
    name = "a dash in the name of a pool, a partition or a role is a mapper name mismatch";
    outcome =
      map core.error.description
        (pool_implementation {
          node.disks = [ "first-copy" ];
          entries.pool = "system-main";
          dependencies = pool_dependencies // {
            partitions.entries = {
              disk = { };
              "boot-files" = { };
            };
          };
        }).errors;
    expectation = [
      (
        "the configuration: name system-main contains a dash, "
        + "the separator of the names of the device mapper"
      )
      (
        "partitions.boot-files: name boot-files contains a dash, "
        + "the separator of the names of the device mapper"
      )
      (
        "disks[0]: name first-copy contains a dash, "
        + "the separator of the names of the device mapper"
      )
      (
        "disks[0]: collection of port system.hardware.disks.(disk) has no "
        + "entry first-copy"
      )
    ];
  }
  {
    name = "a dash in the name of a volume of a subpool is a mapper name mismatch";
    outcome =
      map (found_error: found_error.variant)
        (subpool_outcome {
          names = [
            "system"
            "disk"
          ];
          encryption = "plaintext";
          volumes."vault-root" = volume_record "plaintext";
        }).errors;
    expectation = [ "mapper_name_mismatch" ];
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
    name = "a root names a volume at any depth by its innermost name";
    outcome = root_descriptions {
      partition = "disk";
      volume = "nix";
    };
    expectation = [ ];
  }
  {
    name = "a root whose volume name several places share is a collision";
    outcome = root_descriptions {
      partition = "disk";
      volume = "root";
    };
    expectation = [
      (
        "root.volume: partition disk has several volumes root, at "
        + "system.disk.vault.root and system.disk.vault.nix.root"
      )
    ];
  }
  {
    name = "the places of a volume name are those below its partition";
    outcome = storage.volume_places {
      places = [
        "system.disk.vault.root"
        "system.disk.root"
        "system.diskette.root"
        "system.disk.vault.nix"
      ];
      place = "system.disk";
      name = "root";
    };
    expectation = [
      "system.disk.vault.root"
      "system.disk.root"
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
      device = volume_device "root";
      installation.growth = "/ext4-growth";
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
          entries.pool = "system";
          dependencies = pool_dependencies;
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
    name = "an encrypted place names its path, and a copy names no role unless it states one";
    outcome = {
      filled =
        let
          filled = module_system.filling {
            type = storage.structures.encrypted_place;
            value = {
              place = [
                "system"
                "disk"
                "vault"
              ];
              copies = [ { device = volume_device "vault"; } ];
            };
          };
        in
        {
          inherit (filled) place;
          inherit (builtins.head filled.copies) role;
        };
      other = map (stated_error: stated_error.variant) (
        module_system.type.errors {
          type = storage.structures.encrypted_place;
          value = {
            place = "system.disk.vault";
            copies = [ ];
          };
        }
      );
    };
    expectation = {
      filled = {
        place = [
          "system"
          "disk"
          "vault"
        ];
        role = null;
      };
      other = [ "type_mismatch" ];
    };
  }
  {
    name = "an amount in powers of 1024 and a share up to 100 percent are sizes";
    outcome = map (record: storage.size_errors [ record ]) [
      (size_record "root" "256M")
      (size_record "root" "4G")
      (size_record "root" "33.3%")
      (size_record "root" "0.5%")
      (size_record "root" "100%")
    ];
    expectation = [
      [ ]
      [ ]
      [ ]
      [ ]
      [ ]
    ];
  }
  {
    name = "a size without its unit, a share of zero and one above 100 percent are mismatches";
    outcome =
      map
        (size: map error_variant (storage.size_errors [ (size_record "root" size) ]))
        [
          "256"
          "0%"
          "100.5%"
          "half"
        ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a partition after one that takes the rest is an error, a foreign one is not";
    outcome = {
      system = map error_description (
        storage.size_errors [
          (size_record "root" "100%")
          (size_record "home" "8G")
        ]
      );
      foreign = storage.size_errors [
        (size_record "root" "100%")
        ((size_record "windows" "100%") // { ownership = "foreign"; })
      ];
    };
    expectation = {
      system = [
        (
          "partitions.home.size: expected no partition after root, which takes the "
          + "rest, found the partition home"
        )
      ];
      foreign = [ ];
    };
  }
  {
    name = "the identifier of a partition is a GUID of version 4 from its serial, pool and name";
    outcome =
      let
        first = storage.identifiers.partition {
          serial = "S6B0NL0W000001";
          pool = "system";
          partition = "root";
        };
        second = storage.identifiers.partition {
          serial = "S6B0NL0W000002";
          pool = "system";
          partition = "root";
        };
      in
      {
        form =
          match "[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}" first
          != null;
        distinction = first != second;
      };
    expectation = {
      form = true;
      distinction = true;
    };
  }
  {
    name = "the signature of a disk of MBR is eight hexadecimal digits";
    outcome =
      match "[0-9a-f]{8}" (
        storage.identifiers.signature {
          serial = "S6B0NL0W000001";
          pool = "system";
        }
      ) != null;
    expectation = true;
  }
  {
    name =
      "a bootloader that fills the BIOS boot partition and the EFI system partition it names,"
      + " each of the type of its table, passes";
    outcome = storage.boot_errors (boot_arguments {
      partitions = {
        bios_boot = bios_type;
        efi = system_type;
        root = data_type;
      };
      installation = {
        disk = {
          tool = "/limine-bios-installation";
          pool = "system";
          partition = "bios_boot";
        };
        efi_system = {
          tree = "/trees/efi_system";
          pool = "system";
          partition = "efi";
        };
      };
      formats = [ "vfat" ];
      boot_format = "vfat";
    });
    expectation = [ ];
  }
  {
    name = "a bootloader that names a partition the pool does not declare misses it";
    outcome = map error_description (
      storage.boot_errors (boot_arguments {
        partitions.root = data_type;
        installation.disk = {
          tool = "/grub-bios-installation";
          pool = "system";
          partition = "bios_boot";
        };
      })
    );
    expectation = [
      (
        "the configuration: the bootloader names the partition bios_boot of the pool system,"
        + " which is not declared"
      )
    ];
  }
  {
    name = "an EFI system partition that states the type of data is a mismatch at its type";
    outcome = map error_variant (
      storage.boot_errors (boot_arguments {
        partitions.efi = data_type;
        installation.efi_system = {
          tree = "/grub-efi-system-tree";
          pool = "system";
          partition = "efi";
        };
      })
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a disk of MBR keeps the code of a bootloader for the BIOS in its gap";
    outcome = storage.boot_errors (boot_arguments {
      partitions.root = "83";
      table = "mbr";
      installation.disk = {
        tool = "/grub-bios-installation";
        pool = "system";
        partition = null;
      };
    });
    expectation = [ ];
  }
  {
    name = "a bootloader for the BIOS on a gpt without a BIOS boot partition is a mismatch";
    outcome = map error_variant (
      storage.boot_errors (boot_arguments {
        partitions.root = data_type;
        installation.disk = {
          tool = "/grub-bios-installation";
          pool = "system";
          partition = null;
        };
      })
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a bootloader that names a pool the machine does not declare misses it";
    outcome = map error_variant (
      storage.boot_errors (boot_arguments {
        partitions.root = data_type;
        installation.efi_system = {
          tree = "/trees/efi_system";
          pool = "data";
          partition = "efi";
        };
      })
    );
    expectation = [ "boot_partition_absence" ];
  }
  {
    name = "boot files on a format the bootloader cannot read are a mismatch";
    outcome = map error_description (
      storage.boot_errors (boot_arguments {
        partitions.efi = system_type;
        installation.efi_system = {
          tree = "/trees/efi_system";
          pool = "system";
          partition = "efi";
        };
        formats = [ "vfat" ];
        boot_format = "ext4";
      })
    );
    expectation = [
      (
        "the configuration: expected boot files at /boot on a file system the bootloader reads, "
        + "found the format ext4"
      )
    ];
  }
  {
    name =
      "boot files on a format whose pool compatibility the bootloader states require a pool of"
      + " that compatibility, which the bootloader and the firmware read";
    outcome =
      let
        zfs_arguments =
          compatibility:
          boot_arguments {
            partitions.efi = system_type;
            installation.efi_system = {
              tree = "/trees/efi_system";
              pool = "system";
              partition = "efi";
            };
            boot_format = "zfs";
            pool_compatibilities.zfs = "grub";
          }
          // {
            file_systems = [
              {
                format = "zfs";
                mount_point = "/boot";
                pool_compatibility = compatibility;
              }
            ];
          };
      in
      {
        absent = map error_description (storage.boot_errors (zfs_arguments null));
        foreign = map error_description (
          storage.boot_errors (zfs_arguments "openzfs-2.2")
        );
        stated = storage.boot_errors (zfs_arguments "grub");
      };
    expectation = {
      absent = [
        (
          "the configuration: expected boot files at /boot on a pool of the format zfs of the "
          + "compatibility grub, found a pool without a compatibility"
        )
      ];
      foreign = [
        (
          "the configuration: expected boot files at /boot on a pool of the format zfs of the "
          + "compatibility grub, found a pool of the compatibility openzfs-2.2"
        )
      ];
      stated = [ ];
    };
  }
  {
    name = "a format whose pool compatibility the bootloader leaves open requires none";
    outcome = storage.boot_errors (boot_arguments {
      partitions = { };
      installation = { };
      boot_format = "zfs";
    });
    expectation = [ ];
  }
]
