{ module_system }:
let
  inherit (builtins) attrNames;
  inherit (module_system)
    cardinality
    cost
    marker
    port
    ;
  bare_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.reboot;
  };
  required_port = port {
    adapters = cardinality.required;
    adapter_cost = cost.migration;
  };
  multiple_port = port {
    adapters = cardinality.multiple "flavor";
    adapter_cost = cost.migration;
  };
  role_marker = marker "role";
  binding_port = port {
    adapters = cardinality.multiple "user";
    adapter_cost = cost.activation;
    admission = {
      port = bare_port;
      setting = "accounts";
    };
    binding = {
      port = multiple_port;
      marker = role_marker;
    };
  };
in
[
  {
    name = "a port that states only its cost is an option of a single node";
    outcome = {
      inherit (bare_port)
        module_system_variant
        entry
        admission
        binding
        ;
      adapters = bare_port.adapters.name;
      adapter_cost = bare_port.adapter_cost.name;
      settings = attrNames bare_port.settings.fields;
    };
    expectation = {
      module_system_variant = "port";
      entry = null;
      admission = null;
      binding = null;
      adapters = "optional";
      adapter_cost = "reboot";
      settings = [ ];
    };
  }
  {
    name = "a port states how many adapters it takes, and the noun of an entry of several";
    outcome =
      map
        (stated: {
          adapters = stated.adapters.name;
          inherit (stated) entry;
        })
        [
          required_port
          bare_port
          multiple_port
        ];
    expectation = [
      {
        adapters = "required";
        entry = null;
      }
      {
        adapters = "optional";
        entry = null;
      }
      {
        adapters = "multiple";
        entry = "flavor";
      }
    ];
  }
  {
    name = "a port with an entry retains its admission and its binding";
    outcome = {
      inherit (binding_port.admission) setting;
      marker = binding_port.binding.marker.name;
      inherit (binding_port.binding.port) entry;
    };
    expectation = {
      setting = "accounts";
      marker = "role";
      entry = "flavor";
    };
  }
]
