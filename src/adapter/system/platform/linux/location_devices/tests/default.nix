{ core }:
let
  inherit (builtins) elemAt length tail;
  location_devices = import ../. { inherit core; };
  plaintext_device.path = "PARTUUID=vault-identifier";
  opened_device = {
    path = "/dev/mapper/system-vault";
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
  device_implementation = location_devices.implementation.partition (
    { device, ... }: { interface = { inherit device; }; }
  );
  path_segment = entry: name: { inherit entry name; };
  volume_path =
    names:
    [
      (path_segment "pool" "system")
      (path_segment "partition" "disk")
    ]
    ++ map (path_segment "volume") names;
  volume_device = name: { path = "/dev/mapper/group-${name}"; };
  volume_record = encryption: {
    inherit encryption;
    growth = null;
  };
  volume_outcome_device =
    { names, encryption }:
    location_devices.implementation.volume ({ device, ... }: device) {
      entries.volume = elemAt names (length names - 1);
      entry_path = volume_path names;
      dependencies = {
        subpool.devices.root = volume_device "root";
        volumes.entries.root = volume_record encryption;
      };
    };
  subpool_implementation = location_devices.implementation.subpool {
    implementation =
      {
        location,
        device,
        node,
        ...
      }:
      {
        interface = {
          inherit location device;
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
      entry_path = volume_path (tail (tail names));
      dependencies = {
        pool.devices.disk = plaintext_device;
        partitions.entries.disk = { inherit encryption; };
        volumes.entries = volumes;
      };
    };
  nested_subpool_device =
    enclosing:
    let
      implementation = location_devices.implementation.subpool {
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
          partitions.entries.disk.encryption = false;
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
  subpool_interface = arguments: (subpool_outcome arguments).interface;
  pool_implementation = location_devices.implementation.pool {
    implementation = { node, ... }: { interface = { inherit (node) disks; }; };
    key = "system.hardware.disks.(disk)";
  };
  pool_dependencies.disks.entries.first.serial = "S6B0NL0W000001";
  volume_key = "system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)";
  growth_fake = {
    realizations = [ "boot" ];
    realization = chain: { boot = [ chain ]; };
  };
  volume_adapter = location_devices.file_system_adapter.volume {
    port.key = "${volume_key}.filesystem";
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
  partition_adapter = location_devices.file_system_adapter.partition {
    port.key = "system.storage.pools.(pool).partitions.(partition).filesystem";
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
  growth_rule = {
    reserve = "1G";
    increment = "2G";
    limit = null;
  };
  volume_arguments =
    {
      volume,
      encryption ? false,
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
        (path_segment "pool" "system")
        (path_segment "partition" "vault")
        (path_segment "volume" "root")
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
  dash_expectation = "a name without a dash, which joins the names of the device mapper";
in
[
  {
    name = "a copy of a location on a further disk has a name no volume below the location shares";
    outcome = {
      copy = location_devices.copy_mapper_name [
        "system"
        "disk"
      ] "second";
      volume = location_devices.mapper_name [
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
      dependencies = dependencies false;
    };
    expectation = {
      interface.device = plaintext_device;
    };
  }
  {
    name = "a ciphertext partition hands over the device the unlocking opens";
    outcome = device_implementation {
      inherit entries;
      dependencies = dependencies true;
    };
    expectation = {
      interface.device = opened_device;
    };
  }
  {
    name = "a plaintext volume hands its file system the device its subpool states";
    outcome = volume_outcome_device {
      names = [ "root" ];
      encryption = false;
    };
    expectation = volume_device "root";
  }
  {
    name = "a ciphertext volume at any depth hands over the device its location opens";
    outcome = volume_outcome_device {
      names = [
        "vault"
        "root"
      ];
      encryption = true;
    };
    expectation = {
      path = "/dev/mapper/system-disk-vault-root";
      firmware_drivers = null;
    };
  }
  {
    name =
      "a subpool of a volume receives the container device of that volume, "
      + "from the subpool that encloses it";
    outcome = {
      plaintext = nested_subpool_device (enclosing_subpool false);
      ciphertext = nested_subpool_device (enclosing_subpool true);
      unenclosed_device = nested_subpool_device null;
    };
    expectation = {
      plaintext = volume_device "root";
      ciphertext = {
        path = "/dev/mapper/system-disk-vault-root";
        firmware_drivers = null;
      };
      unenclosed_device = null;
    };
  }
  {
    name = "a subpool of a plaintext partition receives its location and the device of its pool";
    outcome =
      let
        interface = subpool_interface {
          names = [
            "system"
            "disk"
          ];
          encryption = false;
        };
      in
      {
        inherit (interface) location device;
      };
    expectation = {
      location = [
        "system"
        "disk"
      ];
      device = plaintext_device;
    };
  }
  {
    name = "a subpool of a ciphertext partition receives the device its location opens";
    outcome =
      (subpool_interface {
        names = [
          "system"
          "disk"
        ];
        encryption = true;
      }).device;
    expectation = {
      path = "/dev/mapper/system-disk";
      firmware_drivers = null;
    };
  }
  {
    name = "a subpool of a volume at any depth receives the location of that volume";
    outcome =
      (subpool_interface {
        names = [
          "system"
          "disk"
          "vault"
          "inner"
        ];
        encryption = false;
      }).location;
    expectation = [
      "system"
      "disk"
      "vault"
      "inner"
    ];
  }
  {
    name = "a subpool hands every ciphertext volume to the unlocking, keyed by its location";
    outcome =
      (subpool_outcome {
        names = [
          "system"
          "disk"
        ];
        encryption = false;
        volumes.vault = volume_record true;
      }).interface.realization;
    expectation.unlocking = [
      {
        locations = [
          {
            location = [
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
          encryption = false;
          volume_kind = "dataset";
          volumes = {
            vault = volume_record true;
            home = {
              encryption = false;
              growth = growth_rule;
            };
          };
        };
      in
      {
        descriptions = map core.error.description outcome.errors;
        realization = outcome.interface.realization or { };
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
      realization = { };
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
        encryption = false;
        volumes.vault = volume_record true;
      }).interface.volume_settings;
    expectation.vault = volume_record true;
  }
  {
    name = "the label of a file system is its partition, or the path of its volume";
    outcome = map location_devices.file_system_label [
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
    name = "a volume without a limit grows until its group is full";
    outcome = growth_outcome { growth = growth_rule; };
    expectation = {
      interface = {
        mount_point = null;
        device = volume_device "root";
        installation.growth = "/ext4-growth";
        realization.boot = [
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
    };
  }
  {
    name = "the growth of a ciphertext volume grows its opening by its mapper name";
    outcome =
      (builtins.head
        (growth_outcome {
          growth = growth_rule;
          encryption = true;
          unlocking.installation.growth = "/luks-growth";
        }).interface.realization.boot
      ).layers;
    expectation = [
      {
        tool = "/lvm-volume-extension";
        arguments = [
          "/dev/mapper/group-root"
          "2G"
        ];
      }
      {
        tool = "/luks-growth";
        arguments = [ "system-vault-root" ];
      }
      {
        tool = "/ext4-growth";
        arguments = [ "/dev/mapper/system-vault-root" ];
      }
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
    name = "a file system of a volume offers the realizations of the growth beside its own";
    outcome = volume_adapter.realizations;
    expectation = [ "boot" ];
  }
  {
    name = "the file system of a partition that the storage names is the root";
    outcome =
      (partition_adapter.implementation {
        node.mount_point = null;
        entries = {
          pool = "system";
          partition = "vault";
        };
        dependencies = dependencies true // {
          storage.root = {
            pool = "system";
            partition = "vault";
            volume = null;
          };
        };
      }).interface;
    expectation = {
      mount_point = "/";
      device = opened_device;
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
    name = "a dash in the name of a pool, a partition or a role is a mismatch at the name";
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
      "the configuration: expected ${dash_expectation}, found the name system-main"
      "partitions.boot-files: expected ${dash_expectation}, found the name boot-files"
      "disks[0]: expected ${dash_expectation}, found the name first-copy"
      (
        "disks[0]: collection of port system.hardware.disks.(disk) has no "
        + "entry first-copy"
      )
    ];
  }
  {
    name = "a dash in the name of a volume of a subpool is a mismatch at the name";
    outcome =
      map core.error.description
        (subpool_outcome {
          names = [
            "system"
            "disk"
          ];
          encryption = false;
          volumes."vault-root" = volume_record false;
        }).errors;
    expectation = [
      "volumes.vault-root: expected ${dash_expectation}, found the name vault-root"
    ];
  }
]
