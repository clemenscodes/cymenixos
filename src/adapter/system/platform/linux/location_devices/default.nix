{ core }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elem
    elemAt
    filter
    genList
    length
    match
    ;
  inherit (core) error storage;
  inherit (core.module_system) adapter;
  inherit (storage)
    ciphertext_names
    dataset_errors
    error_outcome
    growth_chain
    growth_errors
    installation_tool
    location_names
    realized_outcome
    ;
  root_implementation = storage.implementation.root;
  mapper_name = names: concatStringsSep "-" names;
  copy_mapper_name = names: role: "${mapper_name names}--${role}";
  opened_device =
    names:
    let
      name = mapper_name names;
    in
    {
      path = "/dev/mapper/${name}";
      firmware_drivers = null;
    };
  file_system_label =
    { entries, entry_path }:
    let
      volume_presence = segment: segment.entry == "volume";
      volume_names = location_names (filter volume_presence entry_path);
    in
    if volume_names == [ ] then entries.partition else mapper_name volume_names;
  container_device =
    {
      location,
      device,
      encryption,
    }:
    if encryption then opened_device location else device;
  dash_presence = name: match ".*-.*" name != null;
  name_errors =
    locations:
    let
      name_error =
        location:
        error.mismatch.type {
          inherit (location) path;
          expectation = "a name without a dash, which joins the names of the device mapper";
          finding = "the name ${location.name}";
        };
      dashed_presence = location: dash_presence location.name;
      dashed_locations = filter dashed_presence locations;
    in
    map name_error dashed_locations;
  entry_location = level: name: {
    inherit name;
    path = [
      level
      name
    ];
  };
  entry_locations =
    level: collection:
    let
      collection_entries = if collection == null then { } else collection.entries;
    in
    map (entry_location level) (attrNames collection_entries);
  pool_name_errors =
    arguments:
    let
      roles = arguments.node.disks;
      role_location = position: {
        name = elemAt roles position;
        path = [
          "disks"
          position
        ];
      };
      pool_location = {
        name = arguments.entries.pool;
        path = [ ];
      };
      partitions = arguments.dependencies.partitions or null;
    in
    name_errors (
      [ pool_location ]
      ++ entry_locations "partitions" partitions
      ++ genList role_location (length roles)
    );
  partition_implementation =
    implementation: arguments:
    let
      inherit (arguments) entries dependencies;
      partition = dependencies.partitions.entries.${entries.partition};
      device = container_device {
        location = [
          entries.pool
          entries.partition
        ];
        device = dependencies.pool.devices.${entries.partition};
        inherit (partition) encryption;
      };
    in
    implementation (arguments // { inherit device; });
  volume_implementation =
    implementation: arguments:
    let
      inherit (arguments) entries entry_path dependencies;
      volume = dependencies.volumes.entries.${entries.volume};
      device = container_device {
        location = location_names entry_path;
        device = dependencies.subpool.devices.${entries.volume};
        inherit (volume) encryption;
      };
    in
    implementation (arguments // { inherit device; });
  subpool_implementation =
    { implementation, ... }:
    arguments:
    let
      inherit (arguments) entries entry_path dependencies;
      inherit (dependencies) enclosing;
      location = location_names entry_path;
      partition_name = elemAt location 1;
      partition = dependencies.partitions.entries.${partition_name};
      partition_device = container_device {
        inherit location;
        device = dependencies.pool.devices.${partition_name};
        inherit (partition) encryption;
      };
      enclosing_device = container_device {
        inherit location;
        device = enclosing.devices.${entries.volume};
        inherit (enclosing.volume_settings.${entries.volume}) encryption;
      };
      device =
        if length location <= 2 then
          partition_device
        else if enclosing == null then
          null
        else
          enclosing_device;
      volumes = dependencies.volumes.entries;
      outcome = implementation (
        arguments
        // {
          inherit location device;
        }
      );
      interface = outcome.interface // {
        volume_settings = volumes;
      };
      dataset_presence = interface.volume_kind == "dataset";
      volume_name_errors = name_errors (
        entry_locations "volumes" dependencies.volumes
      );
      kind_errors = if dataset_presence then dataset_errors volumes else [ ];
      errors = volume_name_errors ++ kind_errors;
      encrypted_names = ciphertext_names volumes;
      volume_location = name: {
        location = location ++ [ name ];
        copies = [ { device = interface.devices.${name}; } ];
      };
      unlocking_realization =
        if encrypted_names == [ ] then
          { }
        else
          { unlocking = [ { locations = map volume_location encrypted_names; } ]; };
      full_outcome = realized_outcome (
        outcome // { inherit interface; }
      ) unlocking_realization;
    in
    if errors == [ ] then full_outcome else error_outcome full_outcome errors;
  pool_implementation =
    declaration: arguments:
    let
      errors = pool_name_errors arguments;
      outcome = storage.implementation.pool declaration arguments;
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
  growth_implementation =
    { implementation, growth }:
    arguments:
    let
      inherit (arguments)
        entries
        entry_path
        dependencies
        device
        ;
      outcome = implementation arguments;
      volume_name = entries.volume;
      volume = dependencies.volumes.entries.${volume_name};
      rule = volume.growth;
      inherit (dependencies) subpool unlocking;
      location = location_names entry_path;
      ciphertext_presence = volume.encryption;
      volume_installation =
        if subpool.installation == null then
          null
        else
          subpool.installation.volumes.${volume_name} or null;
      volume_tool = installation_tool volume_installation "growth";
      unlocking_installation =
        if unlocking == null then null else unlocking.installation;
      opening_tool = installation_tool unlocking_installation "growth";
      top_tool = installation_tool (outcome.interface.installation or null) "growth";
      errors = growth_errors {
        inherit
          volume_name
          volume_tool
          opening_tool
          top_tool
          ciphertext_presence
          ;
      };
      opening =
        if ciphertext_presence then
          {
            tool = opening_tool;
            name = mapper_name location;
          }
        else
          null;
      layers = growth_chain {
        inherit rule opening;
        volume = {
          tool = volume_tool;
          device = subpool.devices.${volume_name}.path;
        };
        top = {
          tool = top_tool;
          arguments = [ device.path ];
        };
      };
      growth_realization = growth.realization {
        name = mapper_name location;
        inherit layers;
        sources = [ device.path ];
        inherit (rule) reserve;
        measure.device = device.path;
      };
      outcome_errors = outcome.errors or [ ];
      dataset_presence = subpool.volume_kind == "dataset";
    in
    if rule == null || dataset_presence || outcome_errors != [ ] then
      outcome
    else if errors != [ ] then
      error_outcome outcome errors
    else
      realized_outcome outcome growth_realization;
  partition_file_system_adapter =
    {
      port,
      storage,
      name,
      declaration,
    }:
    adapter (
      declaration
      // {
        inherit port name;
        implementation = partition_implementation (root_implementation {
          inherit (declaration) implementation;
          inherit (storage) key;
        });
      }
    );
  volume_file_system_adapter =
    {
      port,
      storage,
      name,
      declaration,
      growth,
    }:
    let
      declared_realizations = declaration.realizations or [ ];
      realization_absence = realization: !(elem realization declared_realizations);
      growth_realizations = filter realization_absence growth.realizations;
    in
    adapter (
      declaration
      // {
        inherit port name;
        realizations = declared_realizations ++ growth_realizations;
        implementation = volume_implementation (growth_implementation {
          implementation = root_implementation {
            inherit (declaration) implementation;
            inherit (storage) key;
          };
          inherit growth;
        });
      }
    );
in
{
  implementation = {
    partition = partition_implementation;
    volume = volume_implementation;
    subpool = subpool_implementation;
    pool = pool_implementation;
  };
  file_system_adapter = {
    partition = partition_file_system_adapter;
    volume = volume_file_system_adapter;
  };
  inherit
    container_device
    copy_mapper_name
    file_system_label
    mapper_name
    opened_device
    ;
}
