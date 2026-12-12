{ module_system }:
{
  tree,
  configuration,
  keys ? null,
}:
let
  inherit (builtins)
    all
    any
    attrNames
    attrValues
    concatLists
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    genList
    genericClosure
    groupBy
    hasAttr
    head
    isList
    length
    mapAttrs
    removeAttrs
    sort
    stringLength
    substring
    toJSON
    ;
  inherit (module_system)
    dependency
    error
    filling
    record
    structure
    table
    type
    ;
  configuration_check = module_system.configuration {
    inherit tree keys;
    value = configuration;
  };
  inherit (module_system.tree) identifier;
  inherit (table) identity item_key;
  inherit (type) attribute_set_presence;
  instance_text = instance: instance.text;
  instance_directory = instance: instance.directory;
  adapter_selection_presence = instance: instance.adapter != null;
  selected_instances = filter adapter_selection_presence configuration_check.instances;
  instances = table instance_text identity selected_instances;
  instance_list = attrValues instances;
  by_directory = groupBy instance_directory instance_list;
  entry_text = entry: entry.name;
  placeholder_entries =
    record: placeholder:
    let
      placeholder_presence = entry: entry.identifier == placeholder;
    in
    filter placeholder_presence record.entries;
  placeholder_names =
    record: placeholder: map entry_text (placeholder_entries record placeholder);
  leading_names =
    names: count:
    let
      name_count = if length names < count then length names else count;
    in
    genList (elemAt names) name_count;
  placeholder_agreement_presence =
    dependent: candidate: placeholder:
    let
      dependent_names = placeholder_names dependent placeholder;
      candidate_names = placeholder_names candidate placeholder;
      count = length dependent_names;
    in
    leading_names candidate_names count
    == leading_names dependent_names (length candidate_names);
  directory_ancestor_presence =
    ancestor: directory:
    let
      ancestor_length = stringLength ancestor;
      directory_prefix = substring 0 (ancestor_length + 1) directory;
    in
    directory == ancestor || directory_prefix == "${ancestor}/";
  anchor_entries =
    record: directory:
    genList (elemAt record.entries) record.positions.${directory};
  anchor_agreement_presence =
    dependent: candidate:
    let
      shared_anchor_presence =
        directory:
        hasAttr directory candidate.positions
        && directory_ancestor_presence directory dependent.directory
        && directory_ancestor_presence directory candidate.directory;
      shared_anchors = filter shared_anchor_presence (attrNames dependent.positions);
      same_anchor_presence =
        directory:
        anchor_entries dependent directory == anchor_entries candidate directory;
    in
    all same_anchor_presence shared_anchors;
  agreement_presence =
    dependent: candidate:
    let
      entry_identifier = entry: entry.identifier;
      placeholders = map entry_identifier dependent.entries;
    in
    all (placeholder_agreement_presence dependent candidate) placeholders
    && anchor_agreement_presence dependent candidate;
  extra_entries =
    dependent: candidate:
    let
      inherit (candidate) entries;
      occurrence =
        index:
        let
          entry = elemAt entries index;
          preceding_entries = genList (elemAt entries) index;
          same_placeholder_presence = preceding: preceding.identifier == entry.identifier;
        in
        length (filter same_placeholder_presence preceding_entries);
      extra_presence =
        index:
        let
          entry = elemAt entries index;
          dependent_count = length (placeholder_entries dependent entry.identifier);
        in
        occurrence index >= dependent_count;
      indices = genList identity (length entries);
    in
    map (elemAt entries) (filter extra_presence indices);
  extra_names =
    dependent: candidate:
    concatStringsSep "." (map entry_text (extra_entries dependent candidate));
  selection_difference = entry: entry.entry != "adapter";
  reception_names =
    dependent: candidate:
    let
      placeholder_entries = filter selection_difference (
        extra_entries dependent candidate
      );
    in
    concatStringsSep "." (map entry_text placeholder_entries);
  single_place_presence =
    variant:
    elem variant [
      "adapter"
      "collection"
    ];
  port_place_presence =
    variant:
    elem variant [
      "adapter"
      "collection"
      "reception"
      "enclosing"
    ];
  place_port =
    dependency_type:
    if port_place_presence dependency_type.variant then
      dependency_type.port
    else
      dependency_type.element.port;
  reception_place_presence =
    dependency_type: dependency_type.variant == "reception";
  same_port_presence = left: right: left.path == right.path;
  port_naming_presence =
    port: contributor: any (same_port_presence port) contributor.adapter.receivers;
  port_contributions =
    port: contributor:
    let
      receiver_presence = contribution: same_port_presence port contribution.receiver;
    in
    filter receiver_presence results.${contributor.text}.contributions;
  address_agreement_presence =
    instance: contribution:
    let
      address = contribution.address or { };
      path_names =
        name:
        let
          step_presence = step: step.entry == name;
        in
        map entry_text (filter step_presence instance.entry_path);
      entry_agreement_presence =
        name:
        let
          stated_names = address.${name};
          innermost_name = instance.entry_names.${name} or null;
        in
        if isList stated_names then
          path_names name == stated_names
        else
          innermost_name == stated_names;
    in
    all entry_agreement_presence (attrNames address);
  addressed_contributions =
    instance: port: contributor:
    filter (address_agreement_presence instance) (
      port_contributions port contributor
    );
  collection_place_presence =
    dependency_type:
    dependency_type.variant == "collection"
    || (dependency_type.element.variant or null) == "collection";
  enclosing_place_presence =
    dependency_type: dependency_type.variant == "enclosing";
  enclosing_candidates =
    instance: directory:
    let
      path_length = length instance.path;
      enclosure_presence =
        candidate:
        let
          candidate_length = length candidate.path;
          path_prefix = genList (elemAt instance.path) candidate_length;
        in
        candidate.directory == directory
        && candidate_length < path_length
        && path_prefix == candidate.path;
      enclosures = filter enclosure_presence configuration_check.instances;
      depth_order = left: right: length left.path > length right.path;
      nearest_enclosure = head (sort depth_order enclosures);
    in
    if enclosures == [ ] then
      [ ]
    else if nearest_enclosure.adapter == null then
      [ ]
    else
      [ instances.${nearest_enclosure.text} ];
  dependency_candidates =
    instance: dependency_type:
    let
      directory = identifier (place_port dependency_type).path;
      directory_presence = candidate: candidate.directory == directory;
      collection_candidate_presence =
        candidate:
        directory_presence candidate && agreement_presence instance candidate;
      contributor_presence =
        candidate:
        port_naming_presence (place_port dependency_type) candidate
        && agreement_presence instance candidate;
    in
    if collection_place_presence dependency_type then
      filter collection_candidate_presence configuration_check.collections
    else if reception_place_presence dependency_type then
      filter contributor_presence instance_list
    else if enclosing_place_presence dependency_type then
      enclosing_candidates instance directory
    else
      filter (agreement_presence instance) (by_directory.${directory} or [ ]);
  resolution_errors =
    dependency: candidates:
    let
      inherit (dependency) instance dependency_name dependency_type;
      inherit (place_port dependency_type) key;
      inherit (dependency_type) variant;
      single_variant_presence = single_place_presence variant;
      count = length candidates;
      absence = error.absence.dependency {
        inherit (instance) path;
        inherit dependency_name key;
      };
      excess = error.excess.dependency {
        inherit (instance) path;
        inherit dependency_name key count;
      };
    in
    if single_variant_presence && count == 0 then
      [ absence ]
    else if (single_variant_presence || variant == "option") && count > 1 then
      [ excess ]
    else
      [ ];
  resolution =
    instance: dependency_name: dependency_type:
    let
      candidates = dependency_candidates instance dependency_type;
      dependency = { inherit instance dependency_name dependency_type; };
    in
    {
      inherit (dependency_type) variant;
      inherit candidates;
      port = place_port dependency_type;
      collection = collection_place_presence dependency_type;
      entry_instances = concatMap collection_entry_instances candidates;
      errors = resolution_errors dependency candidates;
    };
  place_name = place: place.name;
  instance_resolutions =
    instance:
    let
      place_resolution = place: resolution instance place.name place.type;
      places = dependency.places instance.adapter.dependencies;
    in
    table place_name place_resolution places;
  resolutions = mapAttrs (_: instance_resolutions) instances;
  dependency_errors =
    let
      entry_errors = entry: entry.errors;
      resolved_errors = resolved: concatMap entry_errors (attrValues resolved);
    in
    concatMap resolved_errors (attrValues resolutions);
  receiver_reach =
    receiver: contributor:
    port_naming_presence receiver.port contributor
    && agreement_presence receiver contributor;
  instance_receptions =
    receiver:
    let
      reach = receiver_reach receiver;
    in
    filter reach instance_list;
  receptions = mapAttrs (_: instance_receptions) instances;
  predecessor_texts =
    text:
    let
      candidate_texts = entry: map instance_text entry.candidates;
      entry_texts = entry: map instance_text entry.entry_instances;
      dependency_texts =
        entry:
        let
          inherit (entry) collection;
        in
        if collection then entry_texts entry else candidate_texts entry;
      contributor_texts = map instance_text receptions.${text};
    in
    concatMap dependency_texts (attrValues resolutions.${text})
    ++ contributor_texts;
  predecessors = mapAttrs (text: _: predecessor_texts text) instances;
  removal =
    state:
    let
      inherit (state) remaining_texts;
      remaining_presence = predecessor: hasAttr predecessor remaining_texts;
      predecessor_presence = text: any remaining_presence predecessors.${text};
      predecessor_freedom = text: !(predecessor_presence text);
      remaining_names = attrNames remaining_texts;
      free_texts = filter predecessor_freedom remaining_names;
    in
    if free_texts == [ ] then
      [ ]
    else
      [
        {
          key = state.key + 1;
          remaining_texts = removeAttrs remaining_texts free_texts;
        }
      ];
  instance_mark = _: _: true;
  removal_states = genericClosure {
    startSet = [
      {
        key = 0;
        remaining_texts = mapAttrs instance_mark instances;
      }
    ];
    operator = removal;
  };
  last_removal_state = elemAt removal_states (length removal_states - 1);
  cyclic_remainder = last_removal_state.remaining_texts;
  cycle_membership_presence = predecessor: hasAttr predecessor cyclic_remainder;
  cyclic_predecessors =
    text: filter cycle_membership_presence predecessors.${text};
  cyclic_predecessor = text: head (cyclic_predecessors text);
  cycle_step = step: [ { key = cyclic_predecessor step.key; } ];
  cycle_walk = genericClosure {
    startSet = [ { key = head (attrNames cyclic_remainder); } ];
    operator = cycle_step;
  };
  walk_texts = map item_key cycle_walk;
  walk_length = length walk_texts;
  last_walk_text = elemAt walk_texts (walk_length - 1);
  cycle_entry = cyclic_predecessor last_walk_text;
  walk_indices = genList identity walk_length;
  entry_position_presence = index: elemAt walk_texts index == cycle_entry;
  cycle_start = head (filter entry_position_presence walk_indices);
  cycle_length = walk_length - cycle_start;
  reversed_text =
    index: elemAt walk_texts (cycle_start + cycle_length - 1 - index);
  cycle_texts = genList reversed_text cycle_length;
  text_path = text: instances.${text}.path;
  cycle_paths = map text_path cycle_texts;
  cycle_errors =
    if cyclic_remainder == { } then
      [ ]
    else
      [ (error.cycle { paths = cycle_paths; }) ];
  collection_entry_nodes =
    collection:
    let
      entry_depth = length collection.entries + 1;
      directory_match_presence =
        candidate: candidate.directory == collection.directory;
      entry_node_presence =
        candidate:
        directory_match_presence candidate
        && agreement_presence collection candidate
        && length candidate.entries == entry_depth;
    in
    filter entry_node_presence configuration_check.instances;
  collection_entry_instances =
    collection:
    filter adapter_selection_presence (collection_entry_nodes collection);
  collection_value =
    entry:
    let
      collection = head entry.candidates;
      entry_position = length collection.entries;
      entry_name = candidate: (elemAt candidate.entries entry_position).name;
      candidate_node = candidate: candidate.node;
      entry_nodes = collection_entry_nodes collection;
    in
    if entry.candidates == [ ] then
      null
    else
      {
        inherit (collection) settings;
        entries = table entry_name candidate_node entry_nodes;
        interfaces = table entry_name filled_interface entry.entry_instances;
      };
  filled_interface =
    instance:
    let
      inherit (results.${instance.text}) interface;
      arguments = {
        type = instance.port.interface;
        value = interface;
      };
      conformity = type.errors arguments == [ ];
    in
    if conformity then filling arguments else interface;
  map_value =
    dependent: entry:
    table (extra_names dependent) filled_interface entry.candidates;
  single_value =
    entry:
    if entry.candidates == [ ] then
      null
    else
      filled_interface (head entry.candidates);
  reception_value =
    dependent: entry:
    let
      candidate_values =
        candidate:
        let
          inherit (entry) port;
          contributions = addressed_contributions dependent port candidate;
        in
        map filled_contribution contributions;
      candidate_groups = groupBy (reception_names dependent) entry.candidates;
      group_values = _: candidates: concatMap candidate_values candidates;
    in
    mapAttrs group_values candidate_groups;
  dependency_value =
    dependent: entry:
    if entry.collection then
      collection_value entry
    else if entry.variant == "reception" then
      reception_value dependent entry
    else if entry.variant == "list" then
      map filled_interface entry.candidates
    else if entry.variant == "map" then
      map_value dependent entry
    else
      single_value entry;
  reception_errors =
    arguments:
    let
      type_errors = type.errors arguments;
    in
    if type_errors == [ ] then type.specification_errors arguments else type_errors;
  filled_contribution =
    contribution:
    let
      inherit (contribution.receiver) reception;
      arguments = {
        type = reception.structure;
        inherit (contribution) value;
      };
      conformity = reception != null && reception_errors arguments == [ ];
    in
    if conformity then filling arguments else contribution.value;
  received_records =
    instance:
    let
      contributor_records =
        contributor:
        let
          inherit (instance) port;
          contributions = addressed_contributions instance port contributor;
        in
        map (contribution_record contributor) contributions;
    in
    concatMap contributor_records receptions.${instance.text};
  record_value = received_record: received_record.value;
  received_contributions = instance: map record_value (received_records instance);
  implementation_outcome =
    text: instance:
    let
      place_resolutions = resolutions.${text};
      resolved_dependency = name: dependency_value instance place_resolutions.${name};
    in
    instance.adapter.implementation {
      inherit (instance) node settings collection;
      inherit manifest;
      entries = instance.entry_names;
      inherit (instance) entry_path;
      dependencies = dependency.nesting instance.adapter.dependencies resolved_dependency;
      contributions = received_contributions instance;
      contribution_records = received_records instance;
    };
  shape_mismatch =
    path: expectation: value:
    error.mismatch.type {
      inherit path expectation;
      finding = type.finding value;
    };
  outcome_shape_errors =
    instance: outcome:
    let
      inherit (instance) path;
      contributions = outcome.contributions or [ ];
      implementation_errors = outcome.errors or [ ];
      outcome_mismatch =
        shape_mismatch path "the result of an implementation"
          outcome;
      contribution_mismatch = shape_mismatch (
        path ++ [ "contributions" ]
      ) "a list" contributions;
      error_mismatch = shape_mismatch (
        path ++ [ "errors" ]
      ) "a list" implementation_errors;
      contribution_mismatches =
        if isList contributions then [ ] else [ contribution_mismatch ];
      error_mismatches =
        if isList implementation_errors then [ ] else [ error_mismatch ];
    in
    if attribute_set_presence outcome then
      contribution_mismatches ++ error_mismatches
    else
      [ outcome_mismatch ];
  result =
    text: instance:
    let
      outcome = implementation_outcome text instance;
      stated_outcome = if attribute_set_presence outcome then outcome else { };
      contributions = stated_outcome.contributions or [ ];
      implementation_errors = stated_outcome.errors or [ ];
    in
    {
      interface = stated_outcome.interface or { };
      contributions = if isList contributions then contributions else [ ];
      errors = if isList implementation_errors then implementation_errors else [ ];
      shape_errors = outcome_shape_errors instance outcome;
    };
  results = mapAttrs result instances;
  instance_errors =
    instance:
    map (error.prefixed_error instance.path) results.${instance.text}.errors;
  receiver_conformity =
    receiver:
    type.errors {
      type = type.port;
      value = receiver;
    } == [ ];
  contribution_shape_errors =
    path: contribution:
    let
      receiver = contribution.receiver or null;
      value_absence = error.absence.field {
        path = path ++ [ "value" ];
        structure_name = "contribution";
      };
    in
    if !(attribute_set_presence contribution) then
      [ (shape_mismatch path "a contribution" contribution) ]
    else if !(receiver_conformity receiver) then
      [ (shape_mismatch (path ++ [ "receiver" ]) "a port" receiver) ]
    else if !(hasAttr "value" contribution) then
      [ value_absence ]
    else
      [ ];
  contribution_errors =
    instance: index:
    let
      contribution = elemAt results.${instance.text}.contributions index;
      path = instance.path ++ [
        "contributions"
        index
      ];
      shape_errors = contribution_shape_errors path contribution;
    in
    if shape_errors == [ ] then
      delivered_contribution_errors instance path contribution
    else
      shape_errors;
  delivered_contribution_errors =
    instance: path: contribution:
    let
      inherit (contribution) receiver;
      named_receiver_presence = port_naming_presence receiver instance;
      receiver_instances = by_directory.${identifier receiver.path} or [ ];
      address_presence = candidate: address_agreement_presence candidate contribution;
      delivery_candidate_presence =
        candidate: agreement_presence candidate instance && address_presence candidate;
      requirement_presence = receiver.reception.presence.name == "requirement";
      delivery_presence = any delivery_candidate_presence receiver_instances;
      delivery_absence = requirement_presence && !delivery_presence;
      delivery_error = error.absence.delivery {
        inherit path;
        inherit (receiver) key;
      };
      delivery_errors = if delivery_absence then [ delivery_error ] else [ ];
    in
    if !named_receiver_presence then
      [
        (error.absence.receiver {
          inherit path;
          inherit (receiver) key;
        })
      ]
    else if receiver.reception == null then
      [
        (error.absence.reception {
          inherit path;
          inherit (receiver) key;
        })
      ]
    else
      reception_errors {
        type = receiver.reception.structure;
        inherit (contribution) value;
        inherit path;
      }
      ++ delivery_errors;
  contribution_list_errors =
    instance:
    let
      count = length results.${instance.text}.contributions;
    in
    concatLists (genList (contribution_errors instance) count);
  interface_errors =
    instance:
    type.errors {
      type = instance.port.interface;
      value = results.${instance.text}.interface;
      path = instance.path ++ [ "interface" ];
    };
  settings_digest =
    instance:
    let
      settings_structure = structure "instance settings" {
        port = structure.field instance.port.settings { };
        adapter = structure.field instance.adapter.settings { };
        collection = structure.field instance.port.collection { default = { }; };
      };
    in
    record.digest {
      type = settings_structure;
      value = {
        port = instance.node;
        adapter = instance.settings;
        inherit (instance) collection;
      };
    };
  cost_name = _: field: field.cost.name;
  manifest_entry = instance: {
    inherit (instance) path entry_names;
    adapter_name = instance.adapter.name;
    adapter_cost = instance.port.adapter_cost.name;
    setting_costs = {
      port = mapAttrs cost_name instance.port.settings.fields;
      adapter = mapAttrs cost_name instance.adapter.settings.fields;
    };
    digest = settings_digest instance;
  };
  path_order = left: right: toJSON left.path < toJSON right.path;
  manifest = map manifest_entry (sort path_order instance_list);
  early_errors = tree.errors ++ configuration_check.errors;
  graph_errors = dependency_errors ++ cycle_errors;
  placement_variants = [
    "delivery_absence"
    "receiver_absence"
    "reception_absence"
  ];
  conformity_presence =
    stated_error: !(elem stated_error.variant placement_variants);
  stated_error_table = mapAttrs (_: instance_errors) instances;
  contribution_error_table = mapAttrs (_: contribution_list_errors) instances;
  shape_error_table = mapAttrs (text: _: results.${text}.shape_errors) instances;
  conforming_presence = text: conforming_table.${text};
  clean_presence = text: clean_table.${text};
  predecessor_conformity = text: all conforming_presence predecessors.${text};
  predecessor_cleanness = text: all clean_presence predecessors.${text};
  own_cleanness =
    text:
    shape_error_table.${text} == [ ]
    && stated_error_table.${text} == [ ]
    && contribution_error_table.${text} == [ ];
  checked_interface_errors =
    text: instance:
    if predecessor_cleanness text && own_cleanness text then
      interface_errors instance
    else
      [ ];
  interface_error_table = mapAttrs checked_interface_errors instances;
  instance_conformity =
    text: _:
    let
      conformity_errors = filter conformity_presence contribution_error_table.${text};
    in
    predecessor_conformity text
    && shape_error_table.${text} == [ ]
    && conformity_errors == [ ]
    && interface_error_table.${text} == [ ];
  conforming_table = mapAttrs instance_conformity instances;
  instance_cleanness =
    text: _:
    conforming_table.${text} && predecessor_cleanness text && own_cleanness text;
  clean_table = mapAttrs instance_cleanness instances;
  result_errors =
    text:
    let
      shape_errors = shape_error_table.${text};
      content_errors =
        stated_error_table.${text}
        ++ contribution_error_table.${text}
        ++ interface_error_table.${text};
    in
    if shape_errors == [ ] then content_errors else shape_errors;
  reachable_errors =
    instance:
    if predecessor_conformity instance.text then
      result_errors instance.text
    else
      [ ];
  late_errors = concatMap reachable_errors instance_list;
  instance_record = instance: {
    inherit (instance) path entry_names;
    port_key = instance.port.key;
    adapter_name = instance.adapter.name;
  };

  result_contributions = _: entry: map filled_contribution entry.contributions;
  contribution_record = instance: contribution: {
    inherit (instance) path entry_names;
    inherit (instance.port) key;
    receiver_path = contribution.receiver.path;
    value = filled_contribution contribution;
  };
  instance_contribution_records =
    instance:
    map (contribution_record instance) results.${instance.text}.contributions;
  errors =
    if early_errors != [ ] then
      early_errors
    else if graph_errors != [ ] then
      graph_errors
    else
      late_errors;
in
{
  inherit errors configuration_check manifest;
  interfaces = mapAttrs (_: filled_interface) instances;
  contributions = mapAttrs result_contributions results;
  contribution_records = concatMap instance_contribution_records instance_list;
  instances = mapAttrs (_: instance_record) instances;
}
