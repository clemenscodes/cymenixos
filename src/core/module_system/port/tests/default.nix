{ module_system }:
let
  inherit (builtins) attrNames;
  inherit (module_system)
    cost
    marker
    port
    presence
    ;
  bare_port = port { adapter_cost = cost.reboot; };
  required_port = port {
    adapter_cost = cost.migration;
    presence = presence.requirement;
    entry = "flavor";
  };
  role_marker = marker "role";
  binding_port = port {
    adapter_cost = cost.activation;
    entry = "user";
    admission = {
      port = bare_port;
      setting = "accounts";
    };
    binding = {
      port = required_port;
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
    name = "a port keeps the presence and the entry it states";
    outcome = {
      presence = required_port.presence.name;
      inherit (required_port) entry;
    };
    expectation = {
      presence = "requirement";
      entry = "flavor";
    };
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
        adapter_cost = module_system.cost.activation;
        reception.structure = module_system.structure "work" { };
      })
      (module_system.port {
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
