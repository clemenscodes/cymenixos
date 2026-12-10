{ cymenixos, ... }:
let
  partitions_key = "system.storage.pools.(pool).partitions.(partition)";
  ports = {
    system = {
      storage = {
        key = "system.storage";
        pools = {
          key = "system.storage.pools.(pool)";
          partitions = {
            key = partitions_key;
            subpool.volumes.key = "${partitions_key}.subpool.volumes.(volume)";
          };
        };
      };
      startup.bootloader.key = "system.startup.bootloader";
    };
    flavors.startup.init.key = "flavors.(flavor).startup.init";
  };
  linux = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  outcome =
    root:
    linux.implementation {
      node.root = {
        pool = "system";
        volume = null;
      }
      // root;
      dependencies = {
        pools.system.partitions = [ { name = "root"; } ];
        subpools = { };
        unlocking = null;
      };
    };
  growth_rule = {
    reserve = "1G";
    step = "1G";
    limit = null;
  };
  group = {
    devices.vault = {
      path = "/dev/mapper/system-vault";
      step = "subpool system.disk";
    };
    volume_kind = "block_device";
    installation.volumes.vault.growth = "/lvm-volume-extension";
  };
  dataset_pool = {
    devices.root = {
      path = "vault/root";
      step = "subpool system.disk.vault";
    };
    volume_kind = "dataset";
    installation = {
      growth = "/zfs-growth";
      free_space = "/zfs-free-space";
    };
  };
  nested_outcome =
    {
      container,
      encryption,
      growth ? growth_rule,
    }:
    linux.implementation {
      node.root = {
        pool = "system";
        partition = "disk";
        volume = "root";
      };
      dependencies = {
        pools.system.partitions = [ { name = "disk"; } ];
        subpools = {
          "system.disk" = container // {
            volume_settings.vault = { inherit encryption growth; };
          };
          "system.disk.vault" = dataset_pool;
        };
        unlocking.installation.growth = "/luks-growth";
      };
    };
  growth_programs =
    result:
    let
      bootloader = builtins.head result.contributions;
    in
    builtins.match ".*/bin/volume-growth-(.*)" (
      builtins.head bootloader.value.growths
    );
in
[
  {
    name = "a linux belongs to the storage";
    outcome = {
      port = linux.port.key;
      inherit (linux) name;
    };
    expectation = {
      port = "system.storage";
      name = "linux";
    };
  }
  {
    name = "the interface of the storage states the root of its node";
    outcome = outcome { partition = "root"; };
    expectation = {
      interface.root = {
        pool = "system";
        partition = "root";
        volume = null;
      };
      errors = [ ];
      contributions = [ ];
    };
  }
  {
    name = "a root that names a partition its pool lacks is an error";
    outcome =
      map cymenixos.error.description
        (outcome { partition = "boot"; }).errors;
    expectation = [
      (
        "root.partition: collection of port "
        + "system.storage.pools.(pool).partitions.(partition) has no entry "
        + "boot"
      )
    ];
  }
  {
    name = "a subpool below a dataset is an error";
    outcome =
      map cymenixos.error.description
        (nested_outcome {
          container = dataset_pool // {
            devices.vault = {
              path = "vault/vault";
              step = "subpool system.disk";
            };
          };
          encryption = "plaintext";
          growth = null;
        }).errors;
    expectation = [
      (
        "the configuration: expected a subpool below a volume that is a block device, "
        + "found the subpool below the dataset system.disk.vault"
      )
    ];
  }
  {
    name = "a ciphertext volume with a subpool grows to the bootloader and the init";
    outcome =
      let
        result = nested_outcome {
          container = group;
          encryption = "ciphertext";
        };
      in
      {
        inherit (result) errors;
        receivers = map (contribution: contribution.receiver.key) result.contributions;
        growth = growth_programs result;
      };
    expectation = {
      errors = [ ];
      receivers = [
        "system.startup.bootloader"
        "flavors.(flavor).startup.init"
      ];
      growth = [ "system-disk-vault" ];
    };
  }
  {
    name = "a volume with a subpool that cannot grow it is an error";
    outcome =
      map cymenixos.error.description
        (nested_outcome {
          container = group // {
            installation.volumes = { };
          };
          encryption = "plaintext";
        }).errors;
    expectation = [
      (
        "the configuration: expected a subpool that grows the volume, "
        + "found the rule of growth of the volume vault"
      )
    ];
  }
]
