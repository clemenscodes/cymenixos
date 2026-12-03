{ module_system, error }:
let
  inherit (builtins)
    concatStringsSep
    elem
    elemAt
    filter
    genList
    hasAttr
    isString
    length
    split
    ;
  inherit (module_system)
    adapter
    cost
    structure
    table
    type
    ;
  inherit (structure) field;
  partition_purpose = type.enumeration [
    "data"
    "boot_code"
  ];
  partition_record = structure "partition record" {
    name = field type.text { };
    identifier = field type.text { };
    position = field type.integer { };
    size = field (type.option type.text) { default = null; };
    purpose = field partition_purpose { default = "data"; };
  };
  block_device = structure "block device" {
    path = field type.text { };
    step = field (type.option type.text) { default = null; };
  };
  partition_reference = type.enumeration [
    "identifier"
    "label"
  ];
  encrypted_partition = structure "encrypted partition" {
    pool = field type.text { };
    partition = field type.text { };
    identifier = field type.text { };
    reference = field partition_reference { default = "identifier"; };
  };
  subvolume_mount = structure "subvolume mount" {
    mount_point = field type.text { };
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
    options = field (type.list type.text) {
      default = [ ];
      cost = cost.reboot;
    };
  };
  file_system_interface = structure "file system interface" {
    format = field type.text { };
    device = field type.text { };
    mount_point = field (type.option type.text) { default = null; };
    subvolumes = field (type.map subvolume_mount) { default = { }; };
    writer = field (type.option type.text) { default = null; };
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
    outcome
    // {
      errors = errors ++ (outcome.errors or [ ]);
      contributions = [ ];
    };
  ciphertext_presence =
    { entries, dependencies }:
    let
      partition = dependencies.partitions.entries.${entries.partition};
    in
    partition.encryption == "ciphertext";
  device_errors =
    {
      entries,
      dependencies,
      key,
    }:
    let
      unlocking_absence =
        ciphertext_presence { inherit entries dependencies; }
        && dependencies.unlocking == null;
      absence = error.absence.dependency {
        path = [ ];
        dependency_name = "unlocking";
        inherit key;
      };
    in
    if unlocking_absence then [ absence ] else [ ];
  record_name = record: record.name;
  record_identifier = record: record.identifier;
  partition_device =
    { entries, dependencies, ... }:
    let
      records = dependencies.pool.partitions;
      identifiers = table record_name record_identifier records;
      identifier = identifiers.${entries.partition};
      unlocking_presence =
        ciphertext_presence { inherit entries dependencies; }
        && dependencies.unlocking != null;
    in
    if unlocking_presence then
      dependencies.unlocking.devices.${identifier}
    else
      dependencies.pool.devices.${entries.partition};
  partition_implementation =
    { implementation, key }:
    arguments:
    let
      errors = device_errors {
        inherit (arguments) entries dependencies;
        inherit key;
      };
      device = partition_device arguments;
      outcome = implementation (arguments // { inherit device; });
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
  volume_implementation =
    implementation: arguments:
    let
      inherit (arguments) entries dependencies;
      device = dependencies.subpool.devices.${entries.volume};
    in
    implementation (arguments // { inherit device; });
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
      subpool = subpools."${pool}.${partition}" or null;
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
    else if !(hasAttr volume subpool.devices) then
      [ (absence_error "volume" volume) ]
    else
      [ ];
  partition_file_system_adapter =
    {
      port,
      unlocking,
      storage,
      name,
      declaration,
    }:
    adapter (
      declaration
      // {
        inherit port name;
        implementation = partition_implementation {
          implementation = root_implementation {
            inherit (declaration) implementation;
            inherit (storage) key;
          };
          inherit (unlocking) key;
        };
      }
    );
  volume_file_system_adapter =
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
        implementation = volume_implementation (root_implementation {
          inherit (declaration) implementation;
          inherit (storage) key;
        });
      }
    );
in
{
  structures = {
    inherit
      partition_purpose
      partition_record
      partition_reference
      block_device
      encrypted_partition
      subvolume_mount
      ;
    root = storage_root;
    file_system = {
      settings = file_system_settings;
      interface = file_system_interface;
    };
  };
  implementation = {
    partition = partition_implementation;
    volume = volume_implementation;
    pool = pool_implementation;
  };
  file_system_adapter = {
    partition = partition_file_system_adapter;
    volume = volume_file_system_adapter;
  };
  inherit
    ancestor_directories
    device_retry
    error_outcome
    root_errors
    ;
  mount_step_name =
    mount_point: if mount_point == "/" then "root" else "mount ${mount_point}";
}
