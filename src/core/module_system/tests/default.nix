{ core }:
let
  inherit (builtins) attrNames;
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
in
[
  {
    name = "the module system gathers every concept as a directory";
    outcome = attrNames module_system;
    expectation = [
      "adapter"
      "cardinality"
      "collection"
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
      "reference"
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
]
