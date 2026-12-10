{
  cymenixos,
  module_system,
  ...
}:
let
  constructors = import ../. { inherit (cymenixos) tree error; };
  recursive = import ../../../../../core/module_system/recursion/tests/fixture {
    inherit module_system;
  };
  recursive_constructors = import ../. {
    inherit (recursive) tree;
    inherit (cymenixos) error;
  };
  recursive_ports = recursive_constructors.ports;
  inherit (recursive_ports.system.storage) pools;
  inherit (pools) partitions;
  inherit (partitions) subpool;
  recursive_resolution =
    nested_subpool:
    recursive_constructors.resolution arguments (recursive_ports {
      system = recursive_ports.system {
        storage = recursive_ports.system.storage {
          pools = pools {
            system = pools {
              adapter = "gpt";
              partitions = partitions {
                disk = partitions {
                  adapter = "plain";
                  subpool = subpool {
                    adapter = "lvm";
                    volumes = subpool.volumes {
                      vault = subpool.volumes {
                        adapter = "linear";
                        subpool = nested_subpool;
                      };
                    };
                  };
                };
              };
            };
          };
        };
      };
    });
  subpool_path = [
    "system"
    "storage"
    "pools"
    "system"
    "partitions"
    "disk"
    "subpool"
    "volumes"
    "vault"
    "subpool"
  ];
  arguments.cymenixos.lib.x86_64-linux = { inherit (constructors) ports; };
  resolved = directory: constructors.resolution arguments directory;
  machine = resolved ./machine;
  mismatch = resolved ./mismatch;
  plain_flavors = constructors.resolution arguments (
    constructors.ports { flavors = { }; }
  );
  omission = resolved ./omission;
  error_place = entry: { inherit (entry) variant path; };
in
[
  {
    name = "the settings of a port name the port they fill";
    outcome =
      removeAttrs (constructors.ports.flavors.startup.kernel { adapter = "linux"; })
        [
          "value"
        ];
    expectation = {
      configuration_kind = "port";
      identifier = "flavors/startup/kernel";
    };
  }
  {
    name = "a machine of files resolves to its configuration, each file given the flake";
    outcome = machine;
    expectation = {
      configuration.flavors = {
        default_flavor = "console";
        console.startup.kernel = {
          adapter = "linux";
          parameters = [ "quiet" ];
        };
      };
      errors = [ ];
    };
  }
  {
    name = "a file that states the settings of another port than its place is an error";
    outcome = map error_place mismatch.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "flavors"
          "console"
          "startup"
          "kernel"
        ];
      }
    ];
  }
  {
    name = "a file that states inclusion false leaves its node out, as if it were absent";
    outcome = omission;
    expectation = {
      configuration.flavors = {
        default_flavor = "console";
        console.startup.kernel = {
          adapter = "linux";
          parameters = [ "quiet" ];
        };
      };
      errors = [ ];
    };
  }
  {
    name = "a child that no constructor of cymenixos made is an error";
    outcome = map error_place plain_flavors.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "flavors" ];
      }
    ];
  }
  {
    name = "the place of a recursion takes the constructor of the port it names";
    outcome = recursive_resolution (subpool {
      adapter = "lvm";
      volumes = subpool.volumes {
        root = subpool.volumes { adapter = "linear"; };
      };
    });
    expectation = {
      configuration.system.storage.pools.system = {
        adapter = "gpt";
        partitions.disk = {
          adapter = "plain";
          subpool = {
            adapter = "lvm";
            volumes.vault = {
              adapter = "linear";
              subpool = {
                adapter = "lvm";
                volumes.root.adapter = "linear";
              };
            };
          };
        };
      };
      errors = [ ];
    };
  }
  {
    name = "another constructor at the place of a recursion is an error";
    outcome = map error_place (recursive_resolution (subpool.volumes { })).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = subpool_path;
      }
    ];
  }
]
