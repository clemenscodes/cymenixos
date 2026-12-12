{ core }:
let
  inherit (builtins)
    attrNames
    filter
    mapAttrs
    match
    ;
  inherit (core) module_system;
  inherit (module_system)
    adapter
    cardinality
    contribution
    cost
    error
    filling
    port
    structure
    table
    type
    ;
  stated_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.reboot;
  };
  colliding_adapter = adapter {
    port = stated_port // {
      dependencies.pool = { };
    };
    name = "linux";
    dependencies.pool = { };
    implementation = _: { };
  };
  counted = structure "counted" {
    count = structure.field type.integer { default = 3; };
  };
  recursive = import ../recursion/tests/fixture { inherit module_system; };
  recursive_check =
    value:
    module_system.configuration {
      inherit (recursive) tree;
      inherit value;
      keys = [ "system" ];
    };
  recursive_machine = recursive_check recursive.machine;
  instance_text = instance: instance.text;
  instance_table = table instance_text table.identity recursive_machine.instances;
  pool_text = "system.storage.pools.system.partitions.disk";
  volume_texts = {
    first = "${pool_text}.subpool.volumes.vault";
    second = "${volume_texts.first}.subpool.volumes.root";
    third = "${volume_texts.second}.subpool.volumes.leaf";
    fourth = "${volume_texts.third}.subpool.volumes.tip";
  };
  volume_instances = mapAttrs (_: text: instance_table.${text}) volume_texts;
  subpool_texts = filter (text: match ".*[.]subpool" text != null) (
    attrNames instance_table
  );
  recursive_errors = value: map error.description (recursive_check value).errors;
  volume_key = "system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)";
  nested_machine = leaf_settings: {
    system.storage.pools.system = {
      adapter = "gpt";
      partitions.disk.subpool.volumes.vault.subpool.volumes.root = {
        subpool.volumes.leaf = leaf_settings;
      };
    };
  };
  required_port = port {
    adapters = cardinality.required;
    adapter_cost = cost.activation;
  };
  required_tree = module_system.tree (
    recursive.scope {
      outer = recursive.directory required_port {
        inner =
          recursive.directory (module_system.recursion required_tree.ports.outer)
            { };
        plain = recursive.directory (adapter {
          port = required_tree.ports.outer;
          name = "plain";
          implementation = _: { };
        }) { };
      };
    }
  );
in
[
  {
    name = "the module system gathers every concept as a directory";
    outcome = attrNames module_system;
    expectation = [
      "adapter"
      "cardinality"
      "configuration"
      "contribution"
      "cost"
      "dependency"
      "error"
      "filling"
      "marker"
      "overlay"
      "port"
      "presence"
      "record"
      "recursion"
      "reference"
      "selection"
      "structure"
      "table"
      "tree"
      "type"
    ];
  }
  {
    name = "the tree of the module system offers its helpers of a node and a key";
    outcome = attrNames module_system.tree;
    expectation = [
      "__functor"
      "binding_presence"
      "identifier"
      "key_text"
      "node_keys"
      "port_presence"
    ];
  }
  {
    name = "a port is an option without settings unless it states otherwise";
    outcome = {
      inherit (stated_port) module_system_variant entry;
      presence = stated_port.presence.name;
      settings = stated_port.settings.fields;
    };
    expectation = {
      module_system_variant = "port";
      entry = null;
      presence = "option";
      settings = { };
    };
  }
  {
    name = "an adapter without settings has a structure of its own name";
    outcome = {
      inherit (colliding_adapter) module_system_variant;
      settings = colliding_adapter.settings.fields;
    };
    expectation = {
      module_system_variant = "adapter";
      settings = { };
    };
  }
  {
    name = "an adapter that redeclares a dependency of its port is a field collision";
    outcome = map (entry: {
      inherit (entry) variant field_name structure_name;
    }) colliding_adapter.declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        field_name = "pool";
        structure_name = "linux dependencies";
      }
    ];
  }
  {
    name = "a contribution states its receiver and its value";
    outcome = contribution { key = "receiver"; } { steps = [ ]; };
    expectation = {
      module_system_variant = "contribution";
      receiver.key = "receiver";
      value.steps = [ ];
    };
  }
  {
    name = "the filling of a structure takes its defaults from the types";
    outcome = filling {
      type = counted;
      value = { };
    };
    expectation.count = 3;
  }
  {
    name = "a value that is no integer is a type mismatch of the types";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = counted;
        value.count = "three";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an error of the module system states its variant";
    outcome =
      (error.absence.node {
        path = [ "system" ];
        key = "system";
      }).variant;
    expectation = "node_absence";
  }
  {
    name = "a configuration nests a recursive port at depth 1, 2 and 3";
    outcome = {
      inherit (recursive_machine) errors;
      subpools = subpool_texts;
    };
    expectation = {
      errors = [ ];
      subpools = [
        "${pool_text}.subpool"
        "${volume_texts.first}.subpool"
        "${volume_texts.second}.subpool"
        "${volume_texts.third}.subpool"
      ];
    };
  }
  {
    name = "the entries of an instance are a path in which a placeholder repeats";
    outcome = volume_instances.fourth.entry_path;
    expectation = [
      {
        entry = "pool";
        name = "system";
      }
      {
        entry = "partition";
        name = "disk";
      }
      {
        entry = "volume";
        name = "vault";
      }
      {
        entry = "volume";
        name = "root";
      }
      {
        entry = "volume";
        name = "leaf";
      }
      {
        entry = "volume";
        name = "tip";
      }
    ];
  }
  {
    name = "the names of the entries keep the innermost name of a placeholder that repeats";
    outcome = mapAttrs (_: instance: instance.entry_names) volume_instances;
    expectation =
      let
        names = volume: {
          pool = "system";
          partition = "disk";
          inherit volume;
        };
      in
      {
        first = names "vault";
        second = names "root";
        third = names "leaf";
        fourth = names "tip";
      };
  }
  {
    name =
      "an instance below a recursion counts the entries above its last "
      + "passage through every directory of the recursion";
    outcome = mapAttrs (_: instance: instance.positions) volume_instances;
    expectation =
      let
        positions = count: {
          "system/storage/pools/partitions/subpool" = count;
          "system/storage/pools/partitions/subpool/volumes" = count;
        };
      in
      {
        first = positions 2;
        second = positions 3;
        third = positions 4;
        fourth = positions 5;
      };
  }
  {
    name = "the key of a recursion is never required, whatever the presence of its port";
    outcome =
      (module_system.configuration {
        tree = required_tree;
        value.outer.adapter = "plain";
      }).errors;
    expectation = [ ];
  }
  {
    name = "an error below a recursion names its full nested path";
    outcome = recursive_errors (nested_machine {
      size = "large";
      capacity = 3;
      adapter = "striped";
    });
    expectation = [
      "${volume_texts.third}.capacity: no such key below ${volume_key}"
      "${volume_texts.third}.size: expected an integer, found a text"
      "${volume_texts.third}.adapter: port ${volume_key} has no adapter striped"
    ];
  }
]
