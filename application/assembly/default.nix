{module_system}: {
  structure,
  configuration,
}: let
  inherit (module_system) error filling record type;
  value_errors = type.errors {
    type = structure;
    value = configuration;
  };
  selection_entries =
    map (item: {
      name = record.digest {inherit (item) type value;};
      value = item;
    })
    (builtins.filter (item: item.type.variant == "adapter" && type.selection_presence item.value && item.value.adapter.port.name == item.type.port.name) (type.items {
      type = structure;
      value = configuration;
    }));
  first_selections = builtins.listToAttrs selection_entries;
  grouped_selections = builtins.groupBy (entry: entry.name) selection_entries;
  nodes =
    builtins.mapAttrs (digest: item: {
      inherit digest;
      inherit (item) path;
      paths = map (entry: entry.value.path) grouped_selections.${digest};
      inherit (item.value) adapter;
      settings = filling {
        type = item.value.adapter.settings;
        value = item.value.settings;
      };
    })
    first_selections;
  node_list = builtins.attrValues nodes;
  adapters = builtins.listToAttrs (map (node: {
      name = "${node.adapter.port.name}/${node.adapter.name}";
      value = node.adapter;
    })
    node_list);
  declaration_errors = structure.declaration_errors ++ builtins.concatMap (adapter: adapter.declaration_errors) (builtins.attrValues adapters);
  port_nodes = builtins.groupBy (node: node.adapter.port.name) node_list;
  dependency_port_name = dependency_type:
    if dependency_type.variant == "adapter"
    then dependency_type.port.name
    else dependency_type.element.port.name;
  resolutions = builtins.mapAttrs (_: node:
    builtins.mapAttrs (dependency_name: dependency_type: let
      port_name = dependency_port_name dependency_type;
      candidates = port_nodes.${port_name} or [];
      count = builtins.length candidates;
    in {
      inherit candidates;
      errors =
        if dependency_type.variant == "adapter" && count == 0
        then [
          (error.dependency_absence {
            inherit (node) path;
            inherit dependency_name port_name;
          })
        ]
        else if dependency_type.variant != "list" && count > 1
        then [
          (error.dependency_excess {
            inherit (node) path;
            inherit dependency_name port_name count;
          })
        ]
        else [];
    })
    node.adapter.dependencies)
  nodes;
  dependency_errors = builtins.concatMap (node_resolutions: builtins.concatMap (resolution: resolution.errors) (builtins.attrValues node_resolutions)) (builtins.attrValues resolutions);
  receptions = builtins.groupBy (reception: reception.port_name) (builtins.concatMap (node:
    map (receiver: {
      port_name = receiver.name;
      contributor = node.digest;
    })
    node.adapter.receivers)
  node_list);
  predecessors = builtins.mapAttrs (digest: node:
    builtins.concatMap (resolution: map (candidate: candidate.digest) resolution.candidates) (builtins.attrValues resolutions.${digest})
    ++ map (reception: reception.contributor) (receptions.${node.adapter.port.name} or []))
  nodes;
  removal_states = builtins.genericClosure {
    startSet = [
      {
        key = 0;
        remaining = builtins.mapAttrs (_: _: true) nodes;
      }
    ];
    operator = state: let
      free_digests = builtins.filter (digest: !(builtins.any (predecessor: builtins.hasAttr predecessor state.remaining) predecessors.${digest})) (builtins.attrNames state.remaining);
    in
      if free_digests == []
      then []
      else [
        {
          key = state.key + 1;
          remaining = builtins.removeAttrs state.remaining free_digests;
        }
      ];
  };
  cyclic_remainder = (builtins.elemAt removal_states (builtins.length removal_states - 1)).remaining;
  cyclic_predecessor = digest: builtins.head (builtins.filter (predecessor: builtins.hasAttr predecessor cyclic_remainder) predecessors.${digest});
  cycle_walk = builtins.genericClosure {
    startSet = [{key = builtins.head (builtins.attrNames cyclic_remainder);}];
    operator = step: [{key = cyclic_predecessor step.key;}];
  };
  walk_digests = map (step: step.key) cycle_walk;
  cycle_entry = cyclic_predecessor (builtins.elemAt walk_digests (builtins.length walk_digests - 1));
  cycle_start = builtins.head (builtins.filter (index: builtins.elemAt walk_digests index == cycle_entry) (builtins.genList (index: index) (builtins.length walk_digests)));
  cycle_length = builtins.length walk_digests - cycle_start;
  cycle_digests = builtins.genList (index: builtins.elemAt walk_digests (cycle_start + cycle_length - 1 - index)) cycle_length;
  cycle_errors =
    if cyclic_remainder == {}
    then []
    else [(error.cycle {paths = map (digest: nodes.${digest}.path) cycle_digests;})];
  results =
    builtins.mapAttrs (digest: node: let
      outcome = node.adapter.implementation {
        inherit (node) settings;
        dependencies = builtins.mapAttrs (dependency_name: dependency_type: let
          interfaces = map (candidate: results.${candidate.digest}.interface) resolutions.${digest}.${dependency_name}.candidates;
        in
          if dependency_type.variant == "list"
          then interfaces
          else if interfaces == []
          then null
          else builtins.head interfaces)
        node.adapter.dependencies;
        contributions = map (contribution: contribution.value) (builtins.filter (contribution: contribution.receiver.name == node.adapter.port.name) (builtins.concatMap (reception: results.${reception.contributor}.contributions) (receptions.${node.adapter.port.name} or [])));
      };
    in {
      interface = outcome.interface or {};
      contributions = outcome.contributions or [];
    })
    nodes;
  contribution_errors = builtins.concatMap (node:
    builtins.concatLists (builtins.genList (index: let
      contribution = builtins.elemAt results.${node.digest}.contributions index;
      path = node.path ++ ["contributions" index];
    in
      if !(builtins.any (receiver: receiver.name == contribution.receiver.name) node.adapter.receivers)
      then [
        (error.receiver_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else if contribution.receiver.reception == null
      then [
        (error.reception_absence {
          inherit path;
          port_name = contribution.receiver.name;
        })
      ]
      else
        type.errors {
          type = contribution.receiver.reception;
          inherit (contribution) value;
          inherit path;
        }) (builtins.length results.${node.digest}.contributions)))
  node_list;
  interface_errors = builtins.concatMap (node:
    type.errors {
      type = node.adapter.port.interface;
      value = results.${node.digest}.interface;
      path = node.path ++ ["interface"];
    })
  node_list;
  manifest = map (node: {
    inherit (node) digest paths;
    port_name = node.adapter.port.name;
    adapter_name = node.adapter.name;
    adapter_cost = node.adapter.port.adapter_cost.name;
    setting_costs = builtins.mapAttrs (_: field: field.cost.name) node.adapter.settings.fields;
  }) (builtins.sort (left: right: builtins.toJSON left.path < builtins.toJSON right.path) node_list);
  early_errors = value_errors ++ declaration_errors;
  specification_errors = type.specification_errors {
    type = structure;
    value = configuration;
  };
  graph_errors = dependency_errors ++ cycle_errors;
in
  if early_errors != []
  then {errors = early_errors;}
  else if specification_errors != []
  then {errors = specification_errors;}
  else if graph_errors != []
  then {errors = graph_errors;}
  else if contribution_errors != []
  then {errors = contribution_errors;}
  else if interface_errors != []
  then {errors = interface_errors;}
  else {
    errors = [];
    interfaces = builtins.mapAttrs (_: result: result.interface) results;
    contributions = builtins.mapAttrs (_: result: map (contribution: contribution.value) result.contributions) results;
    inherit manifest;
  }
