{ module_system, error }:
let
  inherit (builtins)
    any
    attrValues
    head
    concatStringsSep
    elem
    elemAt
    filter
    genList
    hasAttr
    hashString
    isString
    length
    match
    split
    substring
    ;
  inherit (module_system)
    adapter
    cost
    structure
    table
    type
    ;
  inherit (structure) field;
  partition_kind = type.enumeration [
    "data"
    "bios_boot"
    "efi_system"
  ];
  partition_ownership = type.enumeration [
    "system"
    "foreign"
  ];
  partition_table = type.enumeration [
    "gpt"
    "mbr"
    "iso9660"
    "memory"
  ];
  partition_record = structure "partition record" {
    name = field type.text { };
    identifier = field type.text { };
    identifiers = field (type.map type.text) { default = { }; };
    position = field type.integer { };
    number = field type.integer { default = 1; };
    size = field type.text { default = "100%"; };
    kind = field partition_kind { default = "data"; };
    ownership = field partition_ownership { default = "system"; };
  };
  firmware_file_system = structure "firmware file system" {
    format = field type.text { };
    mount_point = field type.text { };
  };
  firmware_partition = structure "firmware partition" {
    name = field type.text { };
    kind = field partition_kind { };
    size = field type.text { };
    file_system = field (type.option firmware_file_system) { default = null; };
  };
  preservation = structure "preservation" {
    identifier = field type.text { cost = cost.installation; };
    kind = field partition_kind {
      default = "data";
      cost = cost.installation;
    };
  };
  identifier_digest =
    words: hashString "sha256" (concatStringsSep " " ([ "cymenixos" ] ++ words));
  guid_text =
    digest:
    let
      part = start: count: substring start count digest;
    in
    "${part 0 8}-${part 8 4}-4${part 13 3}-8${part 17 3}-${part 20 12}";
  partition_identifier =
    {
      serial,
      pool,
      partition,
    }:
    guid_text (identifier_digest [
      "partition"
      serial
      pool
      partition
    ]);
  disk_identifier =
    { serial, pool }:
    guid_text (identifier_digest [
      "disk"
      serial
      pool
    ]);
  disk_signature =
    { serial, pool }:
    substring 0 8 (identifier_digest [
      "signature"
      serial
      pool
    ]);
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
    step = field (type.option type.text) { default = null; };
  };
  partition_reference = type.enumeration [
    "identifier"
    "label"
  ];
  partition_copy = structure "partition copy" {
    role = field type.text { };
    identifier = field type.text { };
  };
  encrypted_partition = structure "encrypted partition" {
    pool = field type.text { };
    partition = field type.text { };
    identifier = field type.text { };
    reference = field partition_reference { default = "identifier"; };
    copies = field (type.list partition_copy) { default = [ ]; };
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
  file_system_interface = structure "file system interface" {
    format = field type.text { };
    device = field type.text { };
    mount_point = field (type.option type.text) { default = null; };
    subvolumes = field (type.map subvolume_mount) { default = { }; };
    writer = field (type.option type.text) { default = null; };
    installation = field (type.option file_system_installation) {
      default = null;
    };
  };
  installation_status = {
    presence = 0;
    absence = 4;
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
      partition_kind
      partition_ownership
      partition_table
      partition_record
      firmware_partition
      preservation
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
  boot_errors =
    {
      pool,
      pool_name,
      bootloader,
      file_systems,
    }:
    let
      inherit (bootloader) installation formats files;
      kind_presence = kind: any (record: record.kind == kind) pool.partitions;
      sector_presence = kind_presence "bios_boot" || pool.table == "mbr";
      system_presence = kind_presence "efi_system";
      installation_presence =
        installation.disk != null || installation.efi_system != null;
      fillable_presence =
        (installation.disk != null && sector_presence)
        || (installation.efi_system != null && system_presence);
      absence_error =
        kind_name:
        error.absence.boot_code {
          path = [ ];
          inherit pool_name kind_name;
        };
      unfilled_error =
        kind:
        error.mismatch.type {
          path = [ ];
          expectation = "a bootloader that fills the partition ${kind} of the pool ${pool_name}";
          finding = "a bootloader without an installation for it";
        };
      required_kind = if installation.disk != null then "bios_boot" else "efi_system";
      mount_presence = mount: mount.mount_point == files.mount_point;
      boot_mount_presence =
        file_system:
        mount_presence file_system
        || any mount_presence (attrValues (file_system.subvolumes or { }));
      boot_file_systems = filter boot_mount_presence file_systems;
      boot_format = (head (boot_file_systems ++ [ { format = null; } ])).format;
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
    (
      if installation_presence && !fillable_presence then
        [ (absence_error required_kind) ]
      else
        [ ]
    )
    ++ (
      if kind_presence "bios_boot" && installation.disk == null then
        [ (unfilled_error "bios_boot") ]
      else
        [ ]
    )
    ++ (
      if system_presence && installation.efi_system == null then
        [ (unfilled_error "efi_system") ]
      else
        [ ]
    )
    ++ (if format_presence then [ ] else [ format_error ]);
  firmware_partitions = {
    bios_boot = {
      name = "bios_boot";
      kind = "bios_boot";
      size = "1M";
      file_system = null;
    };
    efi_system = {
      name = "efi_system";
      kind = "efi_system";
      size = "300M";
      file_system = {
        format = "vfat";
        mount_point = "/efi";
      };
    };
  };
  identifiers = {
    partition = partition_identifier;
    disk = disk_identifier;
    signature = disk_signature;
  };
  inherit
    ancestor_directories
    device_retry
    error_outcome
    installation_status
    root_errors
    size_errors
    ;
  mount_step_name =
    mount_point: if mount_point == "/" then "root" else "mount ${mount_point}";
}
