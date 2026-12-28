{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elemAt
    filter
    genList
    isString
    length
    listToAttrs
    split
    ;
  inherit (cymenixos) adapter error ports;
  inherit (cymenixos.storage)
    growth_chain
    growth_errors
    installation_tool
    ;
  inherit (cymenixos.linux.location_devices) container_device mapper_name;
  inherit (ports.system.storage) pools;
  keys = {
    pool = pools.key;
    partition = pools.partitions.key;
    volume = pools.partitions.subpool.volumes.key;
  };
  growth = cymenixos.linux.volume_growth { inherit cymenixos; };
  location_names = location: filter isString (split "[.]" location);
  device_path = device: device.path;
  nested_location =
    dependencies: location:
    let
      inherit (dependencies) subpools;
      names = location_names location;
      depth = length names;
      container_names = genList (elemAt names) (depth - 1);
      container_key = concatStringsSep "." container_names;
      volume_name = elemAt names (depth - 1);
      subpool = subpools.${location};
      container = subpools.${container_key};
      volume = container.volume_settings.${volume_name};
      inherit (volume) encryption;
    in
    {
      inherit
        names
        location
        volume_name
        volume
        encryption
        subpool
        container
        ;
    };
  dataset_error =
    record:
    error.mismatch.type {
      path = [ ];
      expectation = "a subpool below a volume that is a block device";
      finding = "the subpool below the dataset ${record.location}";
    };
  dataset_presence = record: record.container.volume_kind == "dataset";
  growth_presence =
    record: !(dataset_presence record) && record.volume.growth != null;
  growth_record =
    unlocking: record:
    let
      inherit (record)
        names
        volume_name
        volume
        subpool
        container
        ;
      rule = volume.growth;
      ciphertext_presence = record.encryption;
      unlocking_installation =
        if unlocking == null then null else unlocking.installation;
      volume_installation = installation_tool container.installation "volumes";
      volume_tool =
        if volume_installation == null then
          null
        else
          installation_tool (volume_installation.${volume_name} or null) "growth";
      opening_tool = installation_tool unlocking_installation "growth";
      top_tool = installation_tool subpool.installation "growth";
      free_space = installation_tool subpool.installation "free_space";
      device = container_device {
        location = names;
        device = container.devices.${volume_name};
        inherit (volume) encryption;
      };
      space_errors =
        if free_space == null then
          [
            (error.mismatch.type {
              path = [ ];
              expectation = "a subpool that states its free space";
              finding = "the subpool below the volume ${record.location}";
            })
          ]
        else
          [ ];
      errors =
        growth_errors {
          inherit
            volume_name
            volume_tool
            opening_tool
            top_tool
            ciphertext_presence
            ;
        }
        ++ space_errors;
      opening =
        if ciphertext_presence then
          {
            tool = opening_tool;
            name = mapper_name names;
          }
        else
          null;
      layers = growth_chain {
        inherit rule opening;
        volume = {
          tool = volume_tool;
          device = container.devices.${volume_name}.path;
        };
        top = {
          tool = top_tool;
          arguments = [ device.path ];
        };
      };
      growth_realization = growth.realization {
        name = mapper_name names;
        inherit layers;
        sources = map device_path (attrValues subpool.devices);
        inherit (rule) reserve;
        measure.program = free_space;
      };
    in
    {
      inherit errors;
      realization = if errors == [ ] then growth_realization else { };
    };
  record_errors = record: record.errors;
  channel_realization =
    records: channel:
    let
      record_values = record: record.realization.${channel} or [ ];
    in
    {
      name = channel;
      value = concatMap record_values records;
    };
in
adapter {
  port = ports.system.storage;
  name = "linux";
  kernel_interfaces = [ "linux" ];
  inherit (growth) realizations;
  implementation =
    { node, dependencies, ... }:
    let
      inherit (dependencies) subpools unlocking;
      nested_presence = location: length (location_names location) > 2;
      nested_locations = filter nested_presence (attrNames subpools);
      records = map (nested_location dependencies) nested_locations;
      dataset_records = filter dataset_presence records;
      growth_records = map (growth_record unlocking) (filter growth_presence records);
      root_errors = cymenixos.storage.root_errors {
        inherit (node) root;
        inherit (dependencies) pools subpools;
        inherit keys;
      };
    in
    {
      interface = {
        inherit (node) root;
        realization = listToAttrs (
          map (channel_realization growth_records) growth.realizations
        );
      };
      errors =
        root_errors
        ++ map dataset_error dataset_records
        ++ concatMap record_errors growth_records;
    };
}
