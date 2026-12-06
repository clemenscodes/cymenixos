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
        reception
        admission
        binding
        ;
      presence = bare_port.presence.name;
      adapter_cost = bare_port.adapter_cost.name;
      settings = attrNames bare_port.settings.fields;
    };
    expectation = {
      module_system_variant = "port";
      entry = null;
      reception = null;
      admission = null;
      binding = null;
      presence = "option";
      adapter_cost = "reboot";
      settings = [ ];
    };
  }
  {
    name = "a port states how many adapters it takes, and the noun of an entry of several";
    outcome =
      map
        (stated: {
          presence = stated.presence.name;
          inherit (stated) entry;
        })
        [
          required_port
          bare_port
          multiple_port
        ];
    expectation = [
      {
        presence = "requirement";
        entry = null;
      }
      {
        presence = "option";
        entry = null;
      }
      {
        presence = "option";
        entry = "flavor";
      }
    ];
  }
  {
    name = "a port with an entry keeps its admission and its binding";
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
  {
    name = "a port receives its contributions as an option unless it requires them";
    outcome = map (reception_port: reception_port.reception.presence.name) [
      (module_system.port {
        adapters = cardinality.optional;
        adapter_cost = module_system.cost.activation;
        reception.structure = module_system.structure "work" { };
      })
      (module_system.port {
        adapters = cardinality.optional;
        adapter_cost = module_system.cost.activation;
        reception = {
          structure = module_system.structure "work" { };
          presence = module_system.presence.requirement;
        };
      })
    ];
    expectation = [
      "option"
      "requirement"
    ];
  }
]
