{ module_system }:
{
  tree,
  configuration,
  keys ? null,
  channel_structures ? { },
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
    isAttrs
    head
    isList
    length
    listToAttrs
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
  single_location_presence =
    variant:
    elem variant [
      "adapter"
      "collection"
    ];
  port_location_presence =
    variant:
    elem variant [
      "adapter"
      "collection"
      "enclosing"
    ];
  location_port =
    dependency_type:
    if port_location_presence dependency_type.variant then
      dependency_type.port
    else
      dependency_type.element.port;
  realization_location_presence =
    dependency_type: dependency_type.variant == "realizations";
  realization_offer_presence =
    channel: candidate: elem channel candidate.adapter.realizations;
  collection_location_presence =
    dependency_type:
    dependency_type.variant == "collection"
    || (dependency_type.element.variant or null) == "collection";
  enclosing_location_presence =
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
  realization_candidates =
    instance: dependency_type:
    let
      offer_presence =
        candidate:
        candidate.text != instance.text
        && realization_offer_presence dependency_type.channel candidate
        && agreement_presence instance candidate;
    in
    filter offer_presence instance_list;
  dependency_candidates =
    instance: dependency_type:
    if realization_location_presence dependency_type then
      realization_candidates instance dependency_type
    else
      located_candidates instance dependency_type;
  located_candidates =
    instance: dependency_type:
    let
      directory = identifier (location_port dependency_type).path;
      directory_presence = candidate: candidate.directory == directory;
      collection_candidate_presence =
        candidate:
        directory_presence candidate && agreement_presence instance candidate;
    in
    if collection_location_presence dependency_type then
      filter collection_candidate_presence configuration_check.collections
    else if enclosing_location_presence dependency_type then
      enclosing_candidates instance directory
    else
      filter (agreement_presence instance) (by_directory.${directory} or [ ]);
  resolution_errors =
    dependency: candidates:
    let
      inherit (dependency) instance dependency_name dependency_type;
      inherit (location_port dependency_type) key;
      inherit (dependency_type) variant;
      single_variant_presence = single_location_presence variant;
      required_presence =
        single_variant_presence || dependency_type.required or false;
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
    if required_presence && count == 0 then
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
      channel = dependency_type.channel or null;
      dependent_entries = instance.entry_names;
      structure = dependency_type.structure or null;
      port =
        if realization_location_presence dependency_type then
          null
        else
          location_port dependency_type;
      collection = collection_location_presence dependency_type;
      entry_instances = concatMap collection_entry_instances candidates;
      errors = resolution_errors dependency candidates;
    };
  location_name = location: location.name;
  instance_resolutions =
    instance:
    let
      location_resolution = location: resolution instance location.name location.type;
      locations = dependency.locations instance.adapter.dependencies;
    in
    table location_name location_resolution locations;
  resolutions = mapAttrs (_: instance_resolutions) instances;
  dependency_errors =
    let
      entry_errors = entry: entry.errors;
      resolved_errors = resolved: concatMap entry_errors (attrValues resolved);
    in
    concatMap resolved_errors (attrValues resolutions);
  requirement_texts =
    text:
    let
      candidate_texts = entry: map instance_text entry.candidates;
      entry_texts = entry: map instance_text entry.entry_instances;
      dependency_texts =
        entry:
        let
          inherit (entry) collection;
        in
        if entry.variant == "realizations" then
          [ ]
        else if collection then
          entry_texts entry
        else
          candidate_texts entry;
    in
    concatMap dependency_texts (attrValues resolutions.${text});
  requirements = mapAttrs (text: _: requirement_texts text) instances;
  removal =
    state:
    let
      inherit (state) remaining_texts;
      remaining_presence = requirement: hasAttr requirement remaining_texts;
      requirement_presence = text: any remaining_presence requirements.${text};
      requirement_freedom = text: !(requirement_presence text);
      remaining_names = attrNames remaining_texts;
      free_texts = filter requirement_freedom remaining_names;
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
  cycle_membership_presence = requirement: hasAttr requirement cyclic_remainder;
  cyclic_requirements =
    text: filter cycle_membership_presence requirements.${text};
  cyclic_requirement = text: head (cyclic_requirements text);
  cycle_step = step: [ { key = cyclic_requirement step.key; } ];
  cycle_walk = genericClosure {
    startSet = [ { key = head (attrNames cyclic_remainder); } ];
    operator = cycle_step;
  };
  walk_texts = map item_key cycle_walk;
  walk_length = length walk_texts;
  last_walk_text = elemAt walk_texts (walk_length - 1);
  cycle_entry = cyclic_requirement last_walk_text;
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
  offered_values =
    entry: candidate:
    let
      inherit (results.${candidate.text}) realization;
      channel_value =
        if realization == null then null else realization.${entry.channel} or null;
      addressed_presence = isAttrs channel_value && hasAttr "entries" channel_value;
      entry_values = map (name: channel_value.entries.${name} or null) (
        attrValues entry.dependent_entries
      );
      present_values = filter (value: value != null) entry_values;
      entry_value = if present_values == [ ] then null else head present_values;
      stated_value = if addressed_presence then entry_value else channel_value;
    in
    if stated_value == null then
      [ ]
    else if isList stated_value then
      stated_value
    else
      [ stated_value ];
  filled_realization =
    entry: value:
    let
      arguments = {
        type = entry.structure;
        inherit value;
      };
    in
    if value_errors arguments == [ ] then filling arguments else value;
  realization_value =
    entry:
    let
      offered_realizations =
        candidate:
        map (value: {
          inherit (candidate) path entry_names;
          value = filled_realization entry value;
        }) (offered_values entry candidate);
    in
    concatMap offered_realizations entry.candidates;
  realization_value_errors =
    instance:
    let
      entry_errors =
        entry:
        let
          candidate_errors =
            candidate:
            let
              values = offered_values entry candidate;
              offer_errors =
                index:
                value_errors {
                  type = entry.structure;
                  value = elemAt values index;
                  path = candidate.path ++ [
                    "realization"
                    entry.channel
                    index
                  ];
                };
            in
            concatLists (genList offer_errors (length values));
        in
        if entry.variant == "realizations" then
          concatMap candidate_errors entry.candidates
        else
          [ ];
    in
    concatMap entry_errors (attrValues resolutions.${instance.text});
  dependency_value =
    dependent: entry:
    if entry.variant == "realizations" then
      realization_value entry
    else if entry.collection then
      collection_value entry
    else if entry.variant == "list" then
      map filled_interface entry.candidates
    else if entry.variant == "map" then
      map_value dependent entry
    else
      single_value entry;
  value_errors =
    arguments:
    let
      type_errors = type.errors arguments;
    in
    if type_errors == [ ] then type.specification_errors arguments else type_errors;
  implementation_outcome =
    text: instance:
    let
      location_resolutions = resolutions.${text};
      resolved_dependency =
        name: dependency_value instance location_resolutions.${name};
    in
    instance.adapter.implementation {
      inherit (instance) node settings collection;
      inherit manifest reference;
      entries = instance.entry_names;
      inherit (instance) entry_path;
      dependencies = dependency.nesting instance.adapter.dependencies resolved_dependency;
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
      implementation_errors = outcome.errors or [ ];
      outcome_mismatch =
        shape_mismatch path "the result of an implementation"
          outcome;
      error_mismatch = shape_mismatch (
        path ++ [ "errors" ]
      ) "a list" implementation_errors;
      error_mismatches =
        if isList implementation_errors then [ ] else [ error_mismatch ];
    in
    if attribute_set_presence outcome then
      error_mismatches
    else
      [ outcome_mismatch ];
  result =
    text: instance:
    let
      outcome = implementation_outcome text instance;
      stated_outcome = if attribute_set_presence outcome then outcome else { };
      implementation_errors = stated_outcome.errors or [ ];
      stated_interface = stated_outcome.interface or { };
    in
    {
      interface = removeAttrs stated_interface [ "realization" ];
      realization = stated_interface.realization or null;
      errors = if isList implementation_errors then implementation_errors else [ ];
      shape_errors = outcome_shape_errors instance outcome;
    };
  results = mapAttrs result instances;
  instance_errors =
    instance:
    map (error.prefixed_error instance.path) results.${instance.text}.errors;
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
  reference = module_system.reference.machine {
    inherit tree;
    inherit (configuration_check) instances;
  };
  early_errors = tree.errors ++ configuration_check.errors;
  graph_errors = dependency_errors ++ cycle_errors;
  stated_error_table = mapAttrs (_: instance_errors) instances;
  shape_error_table = mapAttrs (text: _: results.${text}.shape_errors) instances;
  conforming_presence = text: conforming_table.${text};
  clean_presence = text: clean_table.${text};
  requirement_conformity = text: all conforming_presence requirements.${text};
  requirement_cleanness = text: all clean_presence requirements.${text};
  own_cleanness =
    text: shape_error_table.${text} == [ ] && stated_error_table.${text} == [ ];
  checked_interface_errors =
    text: instance:
    if requirement_cleanness text && own_cleanness text then
      interface_errors instance
    else
      [ ];
  interface_error_table = mapAttrs checked_interface_errors instances;
  instance_conformity =
    text: _:
    requirement_conformity text
    && shape_error_table.${text} == [ ]
    && interface_error_table.${text} == [ ];
  conforming_table = mapAttrs instance_conformity instances;
  instance_cleanness =
    text: _:
    conforming_table.${text} && requirement_cleanness text && own_cleanness text;
  clean_table = mapAttrs instance_cleanness instances;
  result_errors =
    text:
    let
      shape_errors = shape_error_table.${text};
      content_errors = stated_error_table.${text} ++ interface_error_table.${text};
    in
    if shape_errors == [ ] then content_errors else shape_errors;
  reachable_errors =
    instance:
    if
      requirement_conformity instance.text && realization_value_errors instance == [ ]
    then
      result_errors instance.text
    else
      [ ];
  core_kernel_marker_name = "startup.kernel";
  kernel_presence =
    instance:
    elem core_kernel_marker_name (map (marker: marker.name) instance.port.markers);
  kernel_instances = filter kernel_presence instance_list;
  kernel_interface =
    instance: results.${instance.text}.interface.interface or null;
  flavor_name = instance: instance.entry_names.flavor or null;
  scoped_kernels =
    instance:
    let
      flavor = flavor_name instance;
      same_flavor = kernel: flavor_name kernel == flavor;
    in
    if flavor == null then
      kernel_instances
    else
      filter same_flavor kernel_instances;
  reading_entry_presence = entry: entry.variant == "realizations";
  channel_presence =
    instance:
    instance.adapter.realizations != [ ]
    || any reading_entry_presence (attrValues resolutions.${instance.text});
  statement_error =
    instance:
    error.mismatch.type {
      path = instance.path ++ [ "kernel_interfaces" ];
      expectation =
        "an adapter that states the interfaces of the kernel"
        + " whose realization channels it offers or reads";
      finding = "none";
    };
  kernel_interface_errors =
    instance:
    let
      supported = instance.adapter.kernel_interfaces;
      unsupported_presence =
        kernel:
        let
          stated_value = kernel_interface kernel;
        in
        stated_value != null && !(elem stated_value supported);
      kernel_error =
        kernel:
        error.mismatch.type {
          path = instance.path ++ [ "kernel_interfaces" ];
          expectation =
            "an adapter that supports the interface ${kernel_interface kernel}"
            + " of the kernel of ${toString (flavor_name kernel)}";
          finding = concatStringsSep ", " supported;
        };
    in
    if supported == [ ] && channel_presence instance then
      [ (statement_error instance) ]
    else if supported == [ ] then
      [ ]
    else
      map kernel_error (filter unsupported_presence (scoped_kernels instance));
  reader_presence =
    channel: provider: reader:
    let
      reading_presence =
        entry: entry.variant == "realizations" && entry.channel == channel;
    in
    reader.text != provider.text
    && agreement_presence reader provider
    && any reading_presence (attrValues resolutions.${reader.text});
  unread_realization_errors =
    instance:
    let
      offered_presence = value: value != null && value != [ ];
      unread_presence =
        channel:
        let
          inherit (results.${instance.text}) realization;
          channel_value =
            if realization == null then null else realization.${channel} or null;
          addressed_presence = isAttrs channel_value && hasAttr "entries" channel_value;
          readers = filter (reader_presence channel instance) instance_list;
          entry_reader_presence = name: reader: elem name (attrValues reader.entry_names);
          unread_entry_presence =
            name:
            offered_presence channel_value.entries.${name}
            && !(any (entry_reader_presence name) readers);
          entry_names =
            if addressed_presence then attrNames channel_value.entries else [ ];
        in
        if addressed_presence then
          any unread_entry_presence entry_names
        else
          offered_presence channel_value && readers == [ ];
      unread_error =
        channel:
        error.mismatch.type {
          path = instance.path ++ [
            "realization"
            channel
          ];
          expectation = "a selected adapter that reads the channel ${channel}";
          finding = "none";
        };
    in
    map unread_error (
      filter unread_presence instance.adapter.required_realizations
    );
  realization_structures =
    let
      resolution_entries = concatMap attrValues (attrValues resolutions);
      reading_entries = filter (
        entry: entry.variant == "realizations"
      ) resolution_entries;
      structure_item = entry: {
        name = entry.channel;
        value = entry.structure;
      };
    in
    channel_structures // listToAttrs (map structure_item reading_entries);
  filled_channel_value =
    channel: value:
    let
      structure = realization_structures.${channel} or null;
      filled_value =
        item:
        let
          arguments = {
            type = structure;
            value = item;
          };
        in
        if structure != null && value_errors arguments == [ ] then
          filling arguments
        else
          item;
      addressed_presence = isAttrs value && hasAttr "entries" value;
      listed_values = if isList value then value else [ value ];
    in
    if value == null then
      null
    else if addressed_presence then
      value
      // {
        entries = mapAttrs (
          _: entry_value: filled_channel_value channel entry_value
        ) value.entries;
      }
    else
      map filled_value listed_values;
  filled_instance_realization =
    result:
    if result.realization == null then
      null
    else
      mapAttrs filled_channel_value result.realization;
  late_errors =
    concatMap reachable_errors instance_list
    ++ concatMap kernel_interface_errors instance_list
    ++ concatMap realization_value_errors instance_list
    ++ concatMap unread_realization_errors instance_list;
  instance_record = instance: {
    inherit (instance) path entry_names;
    port_key = instance.port.key;
    adapter_name = instance.adapter.name;
  };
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
  realizations = mapAttrs (_: result: result.realization) results;
  filled_realizations = mapAttrs (_: filled_instance_realization) results;
  instances = mapAttrs (_: instance_record) instances;
}
