{ module_system }:
let
  inherit (builtins) attrNames foldl';
  inherit (module_system)
    adapter
    cardinality
    cost
    port
    structure
    type
    ;
  fixture = import ./fixture { inherit module_system; };
  inherit (fixture) directory scope;
  tree_errors = root: (module_system.tree root).errors;
  bare_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
  };
  port_view = view: name: view.${name};
  port_key = path: (foldl' port_view fixture.tree.ports path).key;
  tree_bootloader = fixture.tree.ports.system.startup.bootloader;
in
[
  {
    name = "a tree whose adapters live beneath their ports has no errors";
    outcome = fixture.tree.errors;
    expectation = [ ];
  }
  {
    name = "the key of a port follows from its directory and the entries above";
    outcome = map port_key [
      [
        "system"
        "startup"
        "bootloader"
      ]
      [ "flavors" ]
      [
        "flavors"
        "startup"
        "kernel"
      ]
      [
        "system"
        "text"
        "editors"
      ]
    ];
    expectation = [
      "system.startup.bootloader"
      "flavors.(flavor)"
      "flavors.(flavor).startup.kernel"
      "system.text.editors.(editor)"
    ];
  }
  {
    name = "a node knows its children and the adapters beneath its port";
    outcome = {
      inherit (fixture.tree.nodes."flavors/startup") children;
      adapters = attrNames fixture.tree.nodes."flavors/startup/kernel".adapters;
    };
    expectation = {
      children = [
        "init"
        "kernel"
      ];
      adapters = [
        "cachyos"
        "linux"
      ];
    };
  }
  {
    name = "an adapter beneath a foreign port is an adapter placement";
    outcome = tree_errors (scope {
      startup = scope {
        bootloader = directory fixture.bootloader_port {
          runit = directory fixture.runit { };
        };
      };
    });
    expectation = [
      {
        variant = "adapter_placement";
        directory = [
          "startup"
          "bootloader"
          "runit"
        ];
        key = "flavors.(flavor).startup.init";
      }
    ];
  }
  {
    name = "an adapter beneath a scope is an adapter placement";
    outcome = tree_errors (scope {
      startup = scope { grub = directory fixture.grub { }; };
    });
    expectation = [
      {
        variant = "adapter_placement";
        directory = [
          "startup"
          "grub"
        ];
        key = "system.startup.bootloader";
      }
    ];
  }
  {
    name =
      "an adapter beneath its port in a directory of another name "
      + "is a name mismatch";
    outcome = tree_errors (scope {
      system = scope {
        startup = scope {
          bootloader = directory fixture.bootloader_port {
            grub_bios = directory fixture.grub { };
          };
        };
      };
    });
    expectation = [
      {
        variant = "name_mismatch";
        directory = [
          "system"
          "startup"
          "bootloader"
          "grub_bios"
        ];
        adapter_name = "grub";
      }
    ];
  }
  {
    name = "a name mismatch names the adapter and its directory";
    outcome = module_system.error.description (
      module_system.error.mismatch.name {
        directory = [
          "bootloader"
          "grub_bios"
        ];
        adapter_name = "grub";
      }
    );
    expectation = "src/bootloader/grub_bios: adapter named grub, not after its directory";
  }
  {
    name = "a directory named like a setting of its port is a name collision";
    outcome = tree_errors (scope {
      bootloader = directory fixture.bootloader_port {
        menu_timeout = scope { };
      };
    });
    expectation = [
      {
        variant = "name_collision";
        directory = [
          "bootloader"
          "menu_timeout"
        ];
        key = "bootloader";
      }
    ];
  }
  {
    name = "a directory named like a key of its node is a name collision";
    outcome = tree_errors (scope {
      kernel = directory bare_port { adapters = scope { }; };
    });
    expectation = [
      {
        variant = "name_collision";
        directory = [
          "kernel"
          "adapters"
        ];
        key = "kernel";
      }
    ];
  }
  {
    name = "neither a port nor an adapter is a declaration mismatch";
    outcome = tree_errors (scope {
      kernel = directory { version = "6.18"; } { };
    });
    expectation = [
      {
        variant = "declaration_mismatch";
        directory = [ "kernel" ];
      }
    ];
  }
  {
    name = "settings of a collection without an entry are a collection absence";
    outcome = tree_errors (scope {
      editors = directory (port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        collection = structure "editors" {
          default_editor = structure.field type.entry { };
        };
      }) { };
    });
    expectation = [
      {
        variant = "collection_absence";
        directory = [ "editors" ];
      }
    ];
  }
  {
    name = "a dependency beside adapters and collections is a dependency shape";
    outcome = tree_errors (scope {
      kernel = directory (port {
        adapters = cardinality.optional;
        adapter_cost = cost.activation;
        dependencies = {
          version = type.text;
        };
      }) { };
    });
    expectation = [
      {
        variant = "dependency_shape";
        directory = [ "kernel" ];
        dependency_name = "version";
      }
    ];
  }
  {
    name = "an adapter keeps the dependencies of its port and adds its own";
    outcome =
      attrNames
        (adapter {
          port = fixture.tree.ports.flavors.startup.init;
          name = "openrc";
          dependencies = {
            bootloader = type.adapter tree_bootloader;
          };
          implementation = _: { };
        }).dependencies;
    expectation = [
      "bootloader"
      "kernel"
    ];
  }
  {
    name = "a node and its adapters have the text of their README";
    outcome = {
      port = fixture.tree.nodes."system/startup/bootloader".description;
      adapter =
        fixture.tree.nodes."system/startup/bootloader".adapters.grub.description;
      scope = fixture.tree.nodes."system/startup".description;
    };
    expectation = {
      port = "The bootloader.";
      adapter = "GRUB.";
      scope = null;
    };
  }
  {
    name = "a family is no node, the walk never enters it and the tree offers it by its directory";
    outcome =
      let
        family_tree = module_system.tree (scope {
          system = scope {
            grub = directory (module_system.family { menu = "grub.cfg"; }) {
              menu = directory null { };
            };
          };
        });
      in
      {
        inherit (family_tree) errors families;
        nodes = attrNames family_tree.nodes;
      };
    expectation = {
      errors = [ ];
      families."system/grub" = {
        menu = "grub.cfg";
        module_system_variant = "family";
      };
      nodes = [
        ""
        "system"
      ];
    };
  }
]
