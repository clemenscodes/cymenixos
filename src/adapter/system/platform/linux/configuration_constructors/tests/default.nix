{
  cymenixos,
  recursion_fixture,
  ...
}:
let
  constructors = import ../. { inherit (cymenixos) tree error; };
  recursive_constructors = import ../. {
    inherit (recursion_fixture) tree;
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
  base_entry = resolved ./base_entry;
  inherit (constructors.ports) flavors;
  inline_flavors =
    entries:
    constructors.resolution arguments (
      constructors.ports { flavors = flavors entries; }
    );
  kernel_flavor = flavors {
    startup = flavors.startup {
      kernel = flavors.startup.kernel { adapter = "linux"; };
    };
  };
  chain = inline_flavors {
    default_flavor = "console";
    console = flavors { base_entry = "middle"; };
    middle = flavors { base_entry = "origin"; };
    origin = kernel_flavor;
  };
  unknown_base = inline_flavors {
    default_flavor = "console";
    console = flavors { base_entry = "desktop"; };
  };
  omitted_base = inline_flavors {
    default_flavor = "console";
    console = flavors { base_entry = "desktop"; };
    desktop = flavors {
      inclusion = false;
      startup = flavors.startup { };
    };
  };
  base_cycle = inline_flavors {
    default_flavor = "console";
    console = flavors { base_entry = "desktop"; };
    desktop = flavors { base_entry = "console"; };
    rescue = flavors { base_entry = "console"; };
  };
  error_location = entry: { inherit (entry) variant path; };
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
    name = "a file that states the settings of another port than its location is an error";
    outcome = map error_location mismatch.errors;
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
    name = "a flavor with a base entry starts from it and replaces what it states";
    outcome = base_entry;
    expectation = {
      configuration.flavors = {
        default_flavor = "console";
        console.startup = {
          init.adapter = "runit";
          initramfs.adapter = "cpio";
          kernel = {
            adapter = "linux";
            firmware_entry = true;
            parameters = [ "quiet" ];
          };
        };
        rescue.startup = {
          initramfs.adapter = "cpio";
          kernel = {
            adapter = "linux";
            parameters = [ "single" ];
          };
        };
      };
      errors = [ ];
    };
  }
  {
    name = "a base entry that has a base entry of its own passes on both";
    outcome = chain.configuration.flavors.console;
    expectation.startup.kernel.adapter = "linux";
  }
  {
    name = "a base entry that names no entry of the collection is an error";
    outcome = map error_location unknown_base.errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "flavors"
          "console"
          "base_entry"
        ];
      }
    ];
  }
  {
    name = "a base entry that names an entry left out is an error";
    outcome = map error_location omitted_base.errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "flavors"
          "console"
          "base_entry"
        ];
      }
    ];
  }
  {
    name = "a cycle of base entries is an error at every entry on it";
    outcome = map (entry: entry.paths) base_cycle.errors;
    expectation = [
      [
        [
          "flavors"
          "console"
        ]
        [
          "flavors"
          "desktop"
        ]
        [
          "flavors"
          "console"
        ]
      ]
      [
        [
          "flavors"
          "desktop"
        ]
        [
          "flavors"
          "console"
        ]
        [
          "flavors"
          "desktop"
        ]
      ]
    ];
  }
  {
    name = "a child that no constructor of cymenixos made is an error";
    outcome = map error_location plain_flavors.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "flavors" ];
      }
    ];
  }
  {
    name = "the location of a recursion takes the constructor of the port it names";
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
    name = "another constructor at the location of a recursion is an error";
    outcome =
      map error_location
        (recursive_resolution (subpool.volumes { })).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = subpool_path;
      }
    ];
  }
]
