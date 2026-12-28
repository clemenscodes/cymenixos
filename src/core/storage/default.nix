{
  module_system,
  error,
  startup,
}:
let
  inherit (builtins)
    any
    attrNames
    attrValues
    concatMap
    head
    concatStringsSep
    elem
    elemAt
    filter
    foldl'
    genList
    hasAttr
    isList
    isString
    listToAttrs
    length
    match
    removeAttrs
    split
    stringLength
    substring
    ;
  inherit (module_system)
    cost
    structure
    table
    type
    ;
  inherit (structure) field list_field;
  partition_ownership = type.enumeration [
    "system"
    "foreign"
  ];
  partition_record = structure "partition record" {
    name = field type.text { };
    identifier = field type.text { };
    identifiers = field (type.map type.text) { default = { }; };
    position = field type.integer { };
    index = field type.integer { default = 1; };
    size = field type.text { default = "100%"; };
    ownership = field partition_ownership { default = "system"; };
  };
  preservation = structure "preservation" {
    identifier = field type.text { cost = cost.installation; };
  };
  partition_location = structure "partition location" {
    pool = field type.text { cost = cost.installation; };
    partition = field type.text { cost = cost.installation; };
  };
  disk_location = structure "disk location" {
    pool = field type.text { cost = cost.installation; };
    partition = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
  };
  amount_pattern = "[1-9][0-9]*[KMGT]";
  share_pattern = "(([1-9][0-9]?)([.][0-9]+)?|0[.][0-9]*[1-9][0-9]*|100([.]0+)?)%";
  remainder_pattern = "100([.]0+)?%";
  size_conformity =
    size: match amount_pattern size != null || match share_pattern size != null;
  remainder_presence = size: match remainder_pattern size != null;
  size_errors =
    records:
    let
      system_presence = record: record.ownership == "system";
      system_records = filter system_presence records;
      positions = genList (position: position) (length system_records);
      size_path = record: [
        "partitions"
        record.name
        "size"
      ];
      malformation_error =
        record:
        error.mismatch.type {
          path = size_path record;
          expectation = "an amount such as 256M or a share such as 50%";
          finding = record.size;
        };
      malformed_presence = record: !(size_conformity record.size);
      remainder_successors =
        position:
        position > 0 && remainder_presence (elemAt system_records (position - 1)).size;
      succession_error =
        position:
        let
          record = elemAt system_records position;
          predecessor = elemAt system_records (position - 1);
        in
        error.mismatch.type {
          path = size_path record;
          expectation = "no partition after ${predecessor.name}, which takes the rest";
          finding = "the partition ${record.name}";
        };
    in
    map malformation_error (filter malformed_presence system_records)
    ++ map succession_error (filter remainder_successors positions);
  block_device = structure "block device" {
    path = field type.text { };
    firmware_drivers = field (type.option (type.list type.text)) {
      default = [ ];
    };
    boot_device = field (type.option type.text) { default = null; };
    layers = list_field startup.structures.early_layer;
  };
  partition_reference = type.enumeration [
    "identifier"
    "label"
  ];
  encryption = type.boolean;
  encrypted_copy = structure "encrypted copy" {
    role = field (type.option type.text) { default = null; };
    device = field block_device { };
  };
  encrypted_location = structure "encrypted location" {
    location = field (type.list type.text) { };
    copies = field (type.list encrypted_copy) { };
  };
  persisted_directory = structure "persisted directory" {
    path = field type.text { };
    owner = field (type.option type.text) { default = null; };
  };
  persisted_file = structure "persisted file" {
    path = field type.text { };
  };
  subvolume_mount = structure "subvolume mount" {
    mount_point = field type.text { };
  };
  growth_rule = structure "volume growth" {
    reserve = field type.text { };
    increment = field type.text { };
    limit = field (type.option type.text) { default = null; };
  };
  storage_root = structure "storage root" {
    pool = field type.text { };
    partition = field type.text { };
    volume = field (type.option type.text) { default = null; };
  };
  file_system_settings = structure "file system" {
    mount_point = field (type.option type.text) {
      default = null;
      cost = cost.reboot;
    };
    owner = field (type.option type.text) {
      default = null;
      cost = cost.activation;
    };
    options = field (type.list type.text) {
      default = [ ];
      cost = cost.reboot;
    };
  };
  file_system_installation = structure "file system installation" {
    probe = field type.text { };
    creation = field type.text { };
    mount = field type.text { };
    growth = field (type.option type.text) { default = null; };
    migration = field (type.option type.text) { default = null; };
    shrinkage = field (type.option type.text) { default = null; };
  };
  file_system_swap_file = structure "file system swap file" {
    creation = field type.text { };
    offset = field type.text { };
  };
  file_system_interface = structure "file system interface" {
    format = field type.text { };
    device = field type.text { };
    mount_point = field (type.option type.text) { default = null; };
    mount_stage = field (type.enumeration [
      "start"
      "initramfs"
    ]) { default = "start"; };
    subvolumes = field (type.map subvolume_mount) { default = { }; };
    renewed_mount_points = list_field type.text;
    pool_compatibility = field (type.option type.text) { default = null; };
    writer = field (type.option type.text) { default = null; };
    installation = field (type.option file_system_installation) {
      default = null;
    };
    swap_file = field (type.option file_system_swap_file) { default = null; };
  };
  growth_status = {
    growth = 0;
    standstill = 3;
  };
  installation_status = {
    conformity = 0;
    vacancy = 4;
    contradiction = 5;
    incompleteness = 6;
    migration = 7;
  };
  device_retry = {
    interval.milliseconds = 250;
    time_bound.milliseconds = 15000;
  };
  path_component_presence = part: isString part && part != "";
  ancestor_directories =
    path:
    let
      components = filter path_component_presence (split "/" path);
      ancestor_components = count: genList (elemAt components) (count + 1);
      ancestor = count: "/" + concatStringsSep "/" (ancestor_components count);
    in
    genList ancestor (length components - 1);
  error_outcome =
    outcome: errors:
    let
      unrealized_interface = removeAttrs outcome.interface [ "realization" ];
      interface_part =
        if hasAttr "interface" outcome then
          { interface = unrealized_interface; }
        else
          { };
    in
    outcome
    // interface_part
    // {
      errors = errors ++ (outcome.errors or [ ]);
    };
  segment_name = segment: segment.name;
  record_name = record: record.name;
  location_names = entry_path: map segment_name entry_path;
  location_key = names: concatStringsSep "." names;
  ciphertext_names =
    volumes:
    let
      ciphertext_presence = name: volumes.${name}.encryption;
    in
    filter ciphertext_presence (attrNames volumes);
  growth_names =
    volumes:
    let
      growth_presence = name: volumes.${name}.growth != null;
    in
    filter growth_presence (attrNames volumes);
  dataset_errors =
    volumes:
    let
      setting_error =
        setting: expectation: finding: name:
        error.mismatch.type {
          path = [
            "volumes"
            name
            setting
          ];
          inherit expectation finding;
        };
      encryption_error =
        setting_error "encryption" "plaintext, since a dataset is no block device"
          "ciphertext";
      growth_error =
        setting_error "growth" "no growth, since a dataset shares its subpool"
          "a rule of growth";
    in
    map encryption_error (ciphertext_names volumes)
    ++ map growth_error (growth_names volumes);
  unique_items = foldl' (
    retained: item: if elem item retained then retained else retained ++ [ item ]
  ) [ ];
  named_table =
    names: name_value:
    listToAttrs (
      map (name: {
        inherit name;
        value = name_value name;
      }) names
    );
  realization_union =
    left: right:
    let
      channel_list =
        value:
        if value == null then
          [ ]
        else if isList value then
          value
        else
          [ value ];
      channels = unique_items (attrNames left ++ attrNames right);
      union_value =
        channel:
        channel_list (left.${channel} or null)
        ++ channel_list (right.${channel} or null);
    in
    named_table channels union_value;
  realized_outcome =
    outcome: realization:
    let
      interface = outcome.interface or { };
    in
    outcome
    // {
      interface = interface // {
        realization = realization_union (interface.realization or { }) realization;
      };
    };
  inherit (table) identity;
  role_errors =
    {
      roles,
      disks,
      key,
    }:
    let
      positions = genList identity (length roles);
      role_absence = position: !(hasAttr (elemAt roles position) disks.entries);
      role_error =
        position:
        error.absence.entry {
          path = [
            "disks"
            position
          ];
          inherit key;
          entry_name = elemAt roles position;
        };
    in
    map role_error (filter role_absence positions);
  pool_implementation =
    { implementation, key }:
    arguments:
    let
      errors = role_errors {
        roles = arguments.node.disks;
        inherit (arguments.dependencies) disks;
        inherit key;
      };
      outcome = implementation arguments;
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
  root_presence =
    { root, entries }:
    root.pool == entries.pool
    && root.partition == entries.partition
    && root.volume == (entries.volume or null);
  mount_point_errors =
    {
      node,
      root_file_system,
      key,
    }:
    let
      mount_point_path = [ "mount_point" ];
      excess_error = error.excess.mount_point {
        path = mount_point_path;
        inherit key;
      };
      collision_error = error.collision.root {
        path = mount_point_path;
        inherit key;
      };
    in
    if root_file_system && node.mount_point != null then
      [ excess_error ]
    else if node.mount_point == "/" then
      [ collision_error ]
    else
      [ ];
  root_implementation =
    { implementation, key }:
    arguments:
    let
      inherit (arguments) node entries dependencies;
      root_file_system = root_presence {
        inherit (dependencies.storage) root;
        inherit entries;
      };
      root_node = node // {
        mount_point = "/";
      };
      file_system_node = if root_file_system then root_node else node;
      errors = mount_point_errors { inherit node root_file_system key; };
      outcome = implementation (arguments // { node = file_system_node; });
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
  last_name =
    key:
    let
      names = filter isString (split "[.]" key);
    in
    elemAt names (length names - 1);
  volume_locations =
    {
      locations,
      location,
      name,
    }:
    let
      prefix = "${location}.";
      prefix_length = stringLength prefix;
      location_presence =
        key: substring 0 prefix_length key == prefix && last_name key == name;
    in
    filter location_presence locations;
  root_errors =
    {
      root,
      pools,
      subpools,
      keys,
    }:
    let
      inherit (root) pool partition volume;
      pool_interface = pools.${pool} or null;
      partition_names = map record_name pool_interface.partitions;
      partition_location = location_key [
        pool
        partition
      ];
      subpool = subpools.${partition_location} or null;
      subpool_volume_locations =
        subpool_location:
        let
          volume_location = name: "${subpool_location}.${name}";
        in
        map volume_location (attrNames subpools.${subpool_location}.devices);
      locations = concatMap subpool_volume_locations (attrNames subpools);
      matches = volume_locations {
        inherit locations;
        location = partition_location;
        name = volume;
      };
      absence_error =
        field_name: entry_name:
        error.absence.entry {
          path = [
            "root"
            field_name
          ];
          key = keys.${field_name};
          inherit entry_name;
        };
      volume_path = [
        "root"
        "volume"
      ];
      volume_absence_error = error.absence.volume {
        path = volume_path;
        partition_name = partition;
      };
      volume_excess_error = error.excess.volume {
        path = volume_path;
        partition_name = partition;
        volume_name = volume;
      };
      volume_collision_error = error.collision.volume {
        path = volume_path;
        partition_name = partition;
        volume_name = volume;
        locations = matches;
      };
    in
    if pool_interface == null then
      [ (absence_error "pool" pool) ]
    else if !(elem partition partition_names) then
      [ (absence_error "partition" partition) ]
    else if volume == null && subpool != null then
      [ volume_absence_error ]
    else if volume == null then
      [ ]
    else if subpool == null then
      [ volume_excess_error ]
    else if matches == [ ] then
      [ (absence_error "volume" volume) ]
    else if length matches > 1 then
      [ volume_collision_error ]
    else
      [ ];
  growth_chain =
    {
      rule,
      volume,
      opening,
      top,
    }:
    let
      limit_arguments = if rule.limit == null then [ ] else [ rule.limit ];
      volume_layer = {
        inherit (volume) tool;
        arguments = [
          volume.device
          rule.increment
        ]
        ++ limit_arguments;
      };
      opening_layers =
        if opening == null then
          [ ]
        else
          [
            {
              inherit (opening) tool;
              arguments = [ opening.name ];
            }
          ];
    in
    [ volume_layer ] ++ opening_layers ++ [ top ];
  growth_errors =
    {
      volume_name,
      volume_tool,
      opening_tool,
      top_tool,
      ciphertext_presence,
    }:
    let
      growth_error =
        expectation:
        error.mismatch.type {
          path = [ ];
          inherit expectation;
          finding = "the rule of growth of the volume ${volume_name}";
        };
      volume_errors =
        if volume_tool == null then
          [ (growth_error "a subpool that grows the volume") ]
        else
          [ ];
      opening_errors =
        if ciphertext_presence && opening_tool == null then
          [ (growth_error "an unlocking that grows the opened volume") ]
        else
          [ ];
      top_errors =
        if top_tool == null then
          [ (growth_error "a layer above the volume that grows") ]
        else
          [ ];
    in
    volume_errors ++ opening_errors ++ top_errors;
  installation_tool =
    installation: name:
    if installation == null then null else installation.${name} or null;
in
{
  structures = {
    inherit
      partition_ownership
      partition_record
      partition_location
      disk_location
      preservation
      partition_reference
      block_device
      encryption
      encrypted_location
      persisted_directory
      persisted_file
      subvolume_mount
      ;
    root = storage_root;
    growth = growth_rule;
    file_system = {
      settings = file_system_settings;
      interface = file_system_interface;
    };
  };
  implementation = {
    root = root_implementation;
    pool = pool_implementation;
  };
  boot_errors =
    {
      pools,
      bootloader,
      file_systems,
    }:
    let
      inherit (bootloader)
        installation
        formats
        pool_compatibilities
        files
        ;
      location_errors =
        location:
        let
          pool_name = location.pool;
          pool = pools.${pool_name} or null;
          partition_name = location.partition;
          stated_records =
            if pool == null || partition_name == null then
              [ ]
            else
              filter (record: record.name == partition_name) pool.partitions;
          record = head (stated_records ++ [ null ]);
          absence_error = error.absence.boot_partition {
            path = [ ];
            inherit pool_name;
            partition_name = if partition_name == null then "none" else partition_name;
          };
        in
        if pool == null then
          [ absence_error ]
        else if partition_name == null || record != null then
          [ ]
        else
          [ absence_error ];
      system_errors =
        if installation.efi_system == null then
          [ ]
        else
          location_errors installation.efi_system;
      disk_errors =
        if installation.disk == null then [ ] else location_errors installation.disk;
      mount_presence = mount: mount.mount_point == files.mount_point;
      boot_mount_presence =
        file_system:
        mount_presence file_system
        || any mount_presence (attrValues (file_system.subvolumes or { }));
      boot_file_systems = filter boot_mount_presence file_systems;
      boot_file_system = head (
        boot_file_systems
        ++ [
          {
            format = null;
            pool_compatibility = null;
          }
        ]
      );
      boot_format = boot_file_system.format;
      required_compatibility =
        if boot_format == null then
          null
        else
          pool_compatibilities.${boot_format} or null;
      stated_compatibility = boot_file_system.pool_compatibility or null;
      compatibility_presence =
        required_compatibility == null
        || stated_compatibility == required_compatibility;
      compatibility_error = error.mismatch.type {
        path = [ ];
        expectation =
          "boot files at ${files.mount_point} on a pool of the format ${boot_format} "
          + "of the compatibility ${required_compatibility}";
        finding =
          if stated_compatibility == null then
            "a pool without a compatibility"
          else
            "a pool of the compatibility ${stated_compatibility}";
      };
      format_error = error.mismatch.type {
        path = [ ];
        expectation = "boot files at ${files.mount_point} on a file system the bootloader reads";
        finding =
          if boot_format == null then
            "no file system at ${files.mount_point}"
          else
            "the format ${boot_format}";
      };
      format_presence = formats == [ ] || elem boot_format formats;
    in
    system_errors
    ++ disk_errors
    ++ (if format_presence then [ ] else [ format_error ])
    ++ (if compatibility_presence then [ ] else [ compatibility_error ]);
  renewal_errors =
    {
      directory,
      file_systems,
      persisted_directories,
    }:
    let
      containment =
        path:
        let
          prefix = if path == "/" then path else "${path}/";
        in
        path == directory || substring 0 (stringLength prefix) directory == prefix;
      deeper_path =
        first: second:
        if stringLength second > stringLength first then second else first;
      deepest_path = paths: foldl' deeper_path "" (filter containment paths);
      mounts =
        file_system: [ file_system ] ++ attrValues (file_system.subvolumes or { });
      mount_point = mount: mount.mount_point;
      mount_point_presence = path: path != null;
      mount_points = filter mount_point_presence (
        map mount_point (concatMap mounts file_systems)
      );
      renewed_mount_points = concatMap (
        file_system: file_system.renewed_mount_points or [ ]
      ) file_systems;
      directory_mount = deepest_path mount_points;
      persisted_path = deepest_path persisted_directories;
      persistence_presence =
        persisted_path != ""
        && stringLength persisted_path >= stringLength directory_mount;
      renewal_error = error.mismatch.type {
        path = [ ];
        expectation =
          "${directory} on a file system that outlasts a start or"
          + " below a persisted directory";
        finding = "the file system at ${directory_mount}, which every start empties";
      };
    in
    if elem directory_mount renewed_mount_points && !persistence_presence then
      [ renewal_error ]
    else
      [ ];
  location_mount_point =
    { location, file_systems }:
    let
      location_presence =
        file_system:
        (file_system.entries.pool or null) == location.pool
        && (file_system.entries.partition or null) == location.partition
        && !(file_system.entries ? volume);
      location_file_systems = filter location_presence file_systems;
    in
    if location_file_systems == [ ] then
      null
    else
      (head location_file_systems).mount_point;
  inherit
    ancestor_directories
    ciphertext_names
    dataset_errors
    device_retry
    error_outcome
    growth_chain
    growth_errors
    growth_status
    installation_status
    installation_tool
    location_key
    location_names
    realized_outcome
    root_errors
    size_errors
    volume_locations
    ;
}
