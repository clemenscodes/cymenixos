{ module_system }:
let
  inherit (builtins) attrNames filter match;
  inherit (module_system)
    cardinality
    cost
    error
    port
    recursion
    structure
    type
    ;
  fixture = import ./fixture { inherit module_system; };
  inherit (fixture) directory scope;
  volumes_node =
    fixture.tree.nodes."system/storage/pools/partitions/subpool/volumes";
  recursion_pattern = ".*/volumes/subpool";
  recursion_identifier = name: match recursion_pattern name != null;
  volumes_view =
    fixture.tree.ports.system.storage.pools.partitions.subpool.volumes;
  bare_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
  };
  setting_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    settings = structure "outer" {
      inner = structure.field (type.option type.text) { default = null; };
    };
  };
  stray_tree = module_system.tree (scope {
    outer = directory bare_port { };
    inner = directory bare_port {
      nested = directory (recursion stray_tree.ports.outer) { };
    };
  });
  scope_tree = module_system.tree (scope {
    outer = scope {
      inner = directory bare_port {
        nested = directory (recursion scope_tree.ports.outer) { };
      };
    };
  });
  self_tree = module_system.tree (scope {
    outer = directory bare_port {
      outer = directory (recursion self_tree.ports.outer) { };
    };
  });
  enclosing_port =
    dependency_type:
    port {
      adapters = cardinality.optional;
      adapter_cost = cost.activation;
      dependencies.enclosing = dependency_type;
    };
  enclosing_errors =
    wrapper:
    let
      enclosing_tree = module_system.tree (scope {
        outer = directory bare_port {
          inner = directory (enclosing_port (
            wrapper (type.enclosing enclosing_tree.ports.outer)
          )) { };
        };
      });
    in
    map error.description enclosing_tree.errors;
  setting_tree = module_system.tree (scope {
    outer = directory setting_port {
      inner = directory (recursion setting_tree.ports.outer) { };
    };
  });
in
[
  {
    name = "a recursion states its variant and the port it names";
    outcome =
      let
        declaration = recursion fixture.tree.ports.system.storage.pools;
      in
      {
        inherit (declaration) module_system_variant;
        inherit (declaration.port) key;
      };
    expectation = {
      module_system_variant = "recursion";
      key = "system.storage.pools.(pool)";
    };
  }
  {
    name = "a tree whose volumes name their subpool again has no errors";
    outcome = fixture.tree.errors;
    expectation = [ ];
  }
  {
    name = "a node names a recursion among its children with the path of its ancestor";
    outcome = {
      inherit (volumes_node) children ancestors;
    };
    expectation = {
      children = [
        "filesystem"
        "subpool"
      ];
      ancestors.subpool = [
        "system"
        "storage"
        "pools"
        "partitions"
        "subpool"
      ];
    };
  }
  {
    name = "the walk of the tree never enters a recursion, so the tree has no node below one";
    outcome = filter recursion_identifier (attrNames fixture.tree.nodes);
    expectation = [ ];
  }
  {
    name = "the ports of a tree name no recursion, so they stay finite";
    outcome = {
      inherit (volumes_view) key;
      filesystem = volumes_view ? filesystem;
      subpool = volumes_view ? subpool;
    };
    expectation = {
      key = "system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)";
      filesystem = true;
      subpool = false;
    };
  }
  {
    name = "a port may name itself as its child";
    outcome = {
      inherit (self_tree) errors;
      inherit (self_tree.nodes.outer) ancestors;
    };
    expectation = {
      errors = [ ];
      ancestors.outer = [ "outer" ];
    };
  }
  {
    name = "a recursion to a port that is no ancestor is a recursion location";
    outcome = map error.description stray_tree.errors;
    expectation = [ "src/inner/nested: recursion to outer, no ancestor port" ];
  }
  {
    name = "a recursion to a scope is a recursion location without a key";
    outcome = map error.description scope_tree.errors;
    expectation = [
      "src/outer/inner/nested: recursion to without a key, no ancestor port"
    ];
  }
  {
    name = "a recursion named like a setting of its port is a name collision";
    outcome = map error.description setting_tree.errors;
    expectation = [
      "src/outer/inner: name already a key of the node of port outer"
    ];
  }
  {
    name =
      "an enclosing location is a dependency of its own, and an option of it "
      + "is a dependency shape, since it is nothing where nothing encloses";
    outcome = {
      enclosing = enclosing_errors (dependency_type: dependency_type);
      option = enclosing_errors type.option;
    };
    expectation = {
      enclosing = [ ];
      option = [
        (
          "src/outer/inner: dependency enclosing is no location of adapters, "
          + "collection, realizations or enclosing node"
        )
      ];
    };
  }
]
