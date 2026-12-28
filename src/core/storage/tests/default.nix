{ core }:
let
  inherit (core) module_system storage;
  location_device.path = "system-vault";
  volume_device = name: { path = "group-${name}"; };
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
    "system.vault".devices.root = location_device;
    "system.disk".devices.vault = location_device;
    "system.disk.vault".devices = {
      root = location_device;
      nix = location_device;
    };
    "system.disk.vault.nix".devices.root = location_device;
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
  root_implementation = storage.implementation.root {
    implementation =
      { node, ... }:
      {
        interface = { inherit (node) mount_point; };
        errors = [ declaration_error ];
      };
    key = "system.storage";
  };
  file_system_outcome =
    {
      mount_point,
      partition,
      volume ? null,
    }:
    root_implementation {
      node = { inherit mount_point; };
      entries = {
        pool = "system";
        partition = "root";
      }
      // (if volume == null then { } else { volume = "root"; });
      dependencies.storage.root = {
        pool = "system";
        inherit partition volume;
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
  growth_rule = {
    reserve = "1G";
    increment = "2G";
    limit = null;
  };
  error_variant = entry: entry.variant;
  error_description = core.error.description;
  size_record = name: size: {
    inherit name size;
    ownership = "system";
  };
  partition_record = name: { inherit name; };
  boot_arguments =
    {
      partitions,
      installation,
      formats ? [ ],
      pool_compatibilities ? { },
      boot_format ? "plain",
    }:
    {
      pools.system = {
        partitions = map partition_record partitions;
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
    name = "a chain of growth runs the volume, its opening and the layer above in order";
    outcome = storage.growth_chain {
      rule = growth_rule // {
        limit = "16G";
      };
      volume = {
        tool = "/volume-growth";
        device = "system-vault";
      };
      opening = {
        tool = "/opening-growth";
        name = "system-disk-vault";
      };
      top = {
        tool = "/subpool-growth";
        arguments = [ "system-disk-vault-opening" ];
      };
    };
    expectation = [
      {
        tool = "/volume-growth";
        arguments = [
          "system-vault"
          "2G"
          "16G"
        ];
      }
      {
        tool = "/opening-growth";
        arguments = [ "system-disk-vault" ];
      }
      {
        tool = "/subpool-growth";
        arguments = [ "system-disk-vault-opening" ];
      }
    ];
  }
  {
    name = "a block device with its path alone conforms to a block device";
    outcome = module_system.type.errors {
      type = storage.structures.block_device;
      value = {
        path = "system-root";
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
    name = "a root whose volume name several locations share is a collision";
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
    name = "the locations of a volume name are those below its partition";
    outcome = storage.volume_locations {
      locations = [
        "system.disk.vault.root"
        "system.disk.root"
        "system.diskette.root"
        "system.disk.vault.nix"
      ];
      location = "system.disk";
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
    name = "a file system beside the root retains its own mount point";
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
    name = "a file system beside the root at / is an error without realizations";
    outcome =
      let
        root_outcome = file_system_outcome {
          mount_point = "/";
          partition = "data";
        };
      in
      {
        descriptions = map core.error.description root_outcome.errors;
        realization = (root_outcome.interface or { }).realization or { };
      };
    expectation = {
      descriptions = [
        "mount_point: mount point / belongs to the root of system.storage"
        declaration_description
      ];
      realization = { };
    };
  }
  {
    name = "the file system of a volume the storage names is the root";
    outcome =
      (file_system_outcome {
        mount_point = null;
        partition = "root";
        volume = "root";
      }).interface;
    expectation.mount_point = "/";
  }
  {
    name = "the file system of the partition below the volume of the root is no root";
    outcome =
      (file_system_outcome {
        mount_point = null;
        partition = "root";
        volume = "home";
      }).interface;
    expectation.mount_point = null;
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
          format = "layered";
          device = location_device.path;
          subvolumes.root = { };
        };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a pool retains the errors of its implementation beside its own";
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
    name = "an encrypted location names its path, and a copy names no role unless it states one";
    outcome = {
      filled =
        let
          filled = module_system.filling {
            type = storage.structures.encrypted_location;
            value = {
              location = [
                "system"
                "disk"
                "vault"
              ];
              copies = [ { device = volume_device "vault"; } ];
            };
          };
        in
        {
          inherit (filled) location;
          inherit (builtins.head filled.copies) role;
        };
      copy_absence = map (stated_error: stated_error.variant) (
        module_system.type.errors {
          type = storage.structures.encrypted_location;
          value = {
            location = "system.disk.vault";
            copies = [ ];
          };
        }
      );
    };
    expectation = {
      filled = {
        location = [
          "system"
          "disk"
          "vault"
        ];
        role = null;
      };
      copy_absence = [ "type_mismatch" ];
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
    name = "a volume of datasets that is ciphertext or states a rule of growth is an error";
    outcome = map core.error.description (
      storage.dataset_errors {
        vault = {
          encryption = true;
          growth = null;
        };
        home = {
          encryption = false;
          growth = growth_rule;
        };
        nix = {
          encryption = false;
          growth = null;
        };
      }
    );
    expectation = [
      (
        "volumes.vault.encryption: expected plaintext, since a dataset is "
        + "no block device, found ciphertext"
      )
      (
        "volumes.home.growth: expected no growth, since a dataset shares "
        + "its subpool, found a rule of growth"
      )
    ];
  }
  {
    name =
      "a bootloader that fills the BIOS boot partition and the EFI system partition it names,"
      + " passes";
    outcome = storage.boot_errors (boot_arguments {
      partitions = [
        "bios_boot"
        "efi"
        "root"
      ];
      installation = {
        disk = {
          tool = "/bios-installation";
          pool = "system";
          partition = "bios_boot";
        };
        efi_system = {
          tree = "/trees/efi_system";
          pool = "system";
          partition = "efi";
        };
      };
      formats = [ "plain" ];
      boot_format = "plain";
    });
    expectation = [ ];
  }
  {
    name = "a bootloader that names a partition the pool does not declare misses it";
    outcome = map error_description (
      storage.boot_errors (boot_arguments {
        partitions = [ "root" ];
        installation.disk = {
          tool = "/bios-installation";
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
    name =
      "a bootloader for the BIOS that names no partition is no error of the boot, since the"
      + " table of its pool decides";
    outcome = storage.boot_errors (boot_arguments {
      partitions = [ "root" ];
      installation.disk = {
        tool = "/bios-installation";
        pool = "system";
        partition = null;
      };
    });
    expectation = [ ];
  }
  {
    name = "a bootloader that names a pool the machine does not declare misses it";
    outcome = map error_variant (
      storage.boot_errors (boot_arguments {
        partitions = [ "root" ];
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
        partitions = [ "efi" ];
        installation.efi_system = {
          tree = "/trees/efi_system";
          pool = "system";
          partition = "efi";
        };
        formats = [ "plain" ];
        boot_format = "other";
      })
    );
    expectation = [
      (
        "the configuration: expected boot files at /boot on a file system the bootloader reads, "
        + "found the format other"
      )
    ];
  }
  {
    name =
      "boot files on a format whose pool compatibility the bootloader states require a pool of"
      + " that compatibility, which the bootloader and the firmware read";
    outcome =
      let
        pooled_arguments =
          compatibility:
          boot_arguments {
            partitions = [ "efi" ];
            installation.efi_system = {
              tree = "/trees/efi_system";
              pool = "system";
              partition = "efi";
            };
            boot_format = "pooled";
            pool_compatibilities.pooled = "reader";
          }
          // {
            file_systems = [
              {
                format = "pooled";
                mount_point = "/boot";
                pool_compatibility = compatibility;
              }
            ];
          };
      in
      {
        absence_errors = map error_description (
          storage.boot_errors (pooled_arguments null)
        );
        foreign = map error_description (
          storage.boot_errors (pooled_arguments "newer")
        );
        stated_errors = storage.boot_errors (pooled_arguments "reader");
      };
    expectation = {
      absence_errors = [
        (
          "the configuration: expected boot files at /boot on a pool of the format pooled of the "
          + "compatibility reader, found a pool without a compatibility"
        )
      ];
      foreign = [
        (
          "the configuration: expected boot files at /boot on a pool of the format pooled of the "
          + "compatibility reader, found a pool of the compatibility newer"
        )
      ];
      stated_errors = [ ];
    };
  }
  {
    name = "a format whose pool compatibility the bootloader leaves open requires none";
    outcome = storage.boot_errors (boot_arguments {
      partitions = [ ];
      installation = { };
      boot_format = "pooled";
    });
    expectation = [ ];
  }
  {
    name =
      "a directory a machine starts from is an error on a file system a start empties, unless a"
      + " persisted directory or a file system that stays contains it";
    outcome =
      let
        root = {
          mount_point = "/";
          renewed_mount_points = [ "/" ];
        };
        renewal_errors =
          file_systems: persisted_directories:
          map core.error.description (
            storage.renewal_errors {
              directory = "/system/files";
              inherit file_systems persisted_directories;
            }
          );
        volume = mount_point: { inherit mount_point; };
        layered_root = {
          mount_point = null;
          subvolumes.root.mount_point = "/";
          renewed_mount_points = [ "/" ];
        };
      in
      {
        renewed = renewal_errors [ root (volume "/store") ] [ "/system/file" ];
        layered = renewal_errors [ layered_root ] [ ];
        persisted = renewal_errors [ root ] [ "/system/files" ];
        ancestor = renewal_errors [ root ] [ "/system" ];
        volume = renewal_errors [ root (volume "/system") ] [ ];
        lasting = renewal_errors [ (volume "/") ] [ ];
      };
    expectation =
      let
        renewal_description =
          "the configuration: expected /system/files on a file system that outlasts a start or"
          + " below a persisted directory, found the file system at /, which every start empties";
      in
      {
        renewed = [ renewal_description ];
        layered = [ renewal_description ];
        persisted = [ ];
        ancestor = [ ];
        volume = [ ];
        lasting = [ ];
      };
  }
]
