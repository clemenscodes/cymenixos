{ cymenixos, ... }:
let
  inherit (builtins)
    any
    attrNames
    attrValues
    baseNameOf
    concatLists
    concatMap
    concatStringsSep
    elemAt
    filter
    fromJSON
    hasAttr
    head
    isString
    length
    split
    toJSON
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    ;
  inherit (packages) lib writeText;
  inherit (lib) optional optionals;
  installation_error =
    expectation: finding:
    error.mismatch.type {
      path = [ "adapter" ];
      inherit expectation finding;
    };
  installation_expectation =
    kind: "a ${kind} whose adapter installs it on a device";
  layer_absence =
    kind: place: interface:
    optional (interface.installation == null) (
      installation_error (installation_expectation kind) "the ${kind} ${place}"
    );
  partition_place = pool_name: record: "${pool_name}.${record.name}";
  tool_names = [
    "probe"
    "creation"
    "growth"
    "migration"
    "shrinkage"
    "mount"
    "opening"
    "closing"
  ];
  tool_entry = installation: name: {
    inherit name;
    value = installation.${name} or null;
  };
  tools =
    installation: builtins.listToAttrs (map (tool_entry installation) tool_names);
  mount_points =
    file_system:
    optional (file_system.mount_point != null) file_system.mount_point
    ++ map (subvolume: subvolume.mount_point) (attrValues file_system.subvolumes);
  file_system_document = replication: file_system: {
    tools = tools file_system.installation;
    mount_points = mount_points file_system;
    inherit replication;
  };
  installed_file_system =
    file_system: file_system != null && file_system.installation != null;
  device =
    { dependencies, ... }:
    let
      inherit (dependencies)
        storage
        pools
        subpools
        unlocking
        swap
        persistence
        bootloader
        disks
        partition_file_systems
        volume_file_systems
        ;
      pool_names = attrNames pools;
      unlocking_presence = unlocking != null;
      disk_document = role: {
        inherit role;
        inherit (disks.entries.${role}) serial namespace;
      };
      opening_document =
        record:
        let
          opened_device = unlocking.devices.${record.identifier} or null;
        in
        if !unlocking_presence || opened_device == null then
          null
        else
          {
            mapper_name = baseNameOf opened_device.path;
            device = opened_device.path;
          };
      volume_document = place: subpool: name: {
        inherit name;
        device = subpool.devices.${name}.path;
        tools = tools (subpool.installation.volumes.${name} or { });
        file_system =
          let
            file_system = volume_file_systems."${place}.${name}" or null;
          in
          if installed_file_system file_system then
            file_system_document "first" file_system
          else
            null;
      };
      subpool_document =
        place:
        let
          subpool = subpools.${place} or null;
        in
        if subpool == null then
          null
        else
          {
            tools = tools subpool.installation;
            volumes = map (volume_document place subpool) (attrNames subpool.devices);
          };
      partition_document =
        pool_name: pool: record:
        let
          place = partition_place pool_name record;
          owner_file_system = partition_file_systems.${place} or null;
          firmware_file_system = pool.file_systems.${record.name} or null;
          file_system =
            if installed_file_system owner_file_system then
              file_system_document "first" owner_file_system
            else if installed_file_system firmware_file_system then
              file_system_document "every" firmware_file_system
            else
              null;
        in
        {
          inherit (record) name number;
          openings =
            let
              copy_record = role: {
                identifier = record.identifiers.${role} or record.identifier;
              };
              copy_openings = map (role: opening_document (copy_record role)) pool.disks;
            in
            filter (opening: opening != null) copy_openings;
          subpool = subpool_document place;
          inherit file_system;
          shrinkage =
            if installed_file_system owner_file_system then
              owner_file_system.installation.shrinkage or null
            else
              null;
        };
      table_document = pool: role: {
        inherit role;
        table = fromJSON pool.tables.${role};
      };
      pool_document =
        pool_name:
        let
          pool = pools.${pool_name};
        in
        {
          name = pool_name;
          roles = pool.disks;
          tables = map (table_document pool) pool.disks;
          partitions = map (partition_document pool_name pool) pool.partitions;
        };
      unlocking_document =
        if unlocking_presence && unlocking.installation != null then
          {
            tools = tools unlocking.installation;
            inherit (unlocking.installation) key_source enrollment;
            overhead = if unlocking.writer == null then 0 else unlocking.writer.overhead;
          }
        else
          null;
      root_layer_presence =
        interface: interface != null && interface.installation != null;
      root_layer_document = name: interface: {
        inherit name;
        tools = tools interface.installation;
      };
      root_layers =
        optional (root_layer_presence swap) (root_layer_document "swap" swap)
        ++ optional (root_layer_presence persistence) (
          root_layer_document "persistence" persistence
        );
      root_pool_name = storage.root.pool;
      root_pool = pools.${root_pool_name} or null;
      document = {
        root_pool = root_pool_name;
        disks = map disk_document (attrNames disks.entries);
        pools = map pool_document pool_names;
        unlocking = unlocking_document;
        inherit root_layers;
        boot_code = {
          inherit (bootloader.installation) disk efi_system boot_tree;
          boot_mount_point = bootloader.files.mount_point;
        };
      };
      pool_errors =
        pool_name:
        let
          pool = pools.${pool_name};
          file_system_member =
            record: hasAttr (partition_place pool_name record) partition_file_systems;
          spanning_partition =
            record: record.ownership == "system" && file_system_member record;
          spanning_partitions = filter spanning_partition pool.partitions;
          spanning_names = concatStringsSep ", " (
            map (record: record.name) spanning_partitions
          );
          span_presence = length pool.disks > 1 && spanning_partitions != [ ];
          span_expectation = "a pool of several disks whose partitions contain subpools alone";
          span_finding = "the partitions ${spanning_names} of the pool ${pool_name}";
          span_error = installation_error span_expectation span_finding;
          disk_absence = error.absence.disk {
            path = [ ];
            inherit pool_name;
          };
          table_expectation = "a pool whose adapter states its tables";
          table_absence = installation_error table_expectation "the pool ${pool_name}";
        in
        optional (pool.tables == { }) table_absence
        ++ optional span_presence span_error
        ++ optional (pool.disks == [ ]) disk_absence;
      file_system_errors =
        file_systems:
        let
          file_system_error =
            place: layer_absence "file system" place file_systems.${place};
        in
        concatMap file_system_error (attrNames file_systems);
      subpool_error = place: layer_absence "subpool" place subpools.${place};
      unlocking_requirement = unlocking_presence && unlocking.devices != { };
      unlocking_errors = optionals unlocking_requirement (
        layer_absence "unlocking" "of the machine" unlocking
      );
      boot_errors = optionals (root_pool != null) (
        cymenixos.storage.boot_errors {
          pool = root_pool;
          pool_name = root_pool_name;
          inherit bootloader;
          file_systems =
            attrValues partition_file_systems
            ++ attrValues volume_file_systems
            ++ attrValues root_pool.file_systems;
        }
      );
      boot_mount = bootloader.files.mount_point;
      mount_member =
        file_system:
        file_system.mount_point == boot_mount
        || any (subvolume: subvolume.mount_point == boot_mount) (
          attrValues (file_system.subvolumes or { })
        );
      boot_places =
        filter (place: mount_member partition_file_systems.${place}) (
          attrNames partition_file_systems
        )
        ++ filter (place: mount_member volume_file_systems.${place}) (
          attrNames volume_file_systems
        );
      place_parts = place: filter isString (split "[.]" place);
      plaintext_presence =
        place:
        let
          parts = place_parts place;
          pool_name = elemAt parts 0;
          partition_name = elemAt parts 1;
          records = filter (record: record.name == partition_name) (
            pools.${pool_name}.partitions or [ ]
          );
          identifier = if records == [ ] then null else (head records).identifier;
        in
        identifier != null
        && !(unlocking_presence && hasAttr identifier unlocking.devices);
      plaintext_places = filter plaintext_presence boot_places;
      plaintext_text = concatStringsSep ", " plaintext_places;
      key_file_presence =
        unlocking_presence
        && unlocking.installation != null
        && unlocking.installation.key_source != null;
      secret_expectation =
        "boot files on an encrypted partition, "
        + "since the archive of the early files contains the key of a disk";
      secret_finding = "the early files on the plaintext file system ${plaintext_text}";
      secret_presence =
        key_file_presence
        && bootloader.early_archive != null
        && plaintext_places != [ ];
      secret_errors = optional secret_presence (
        installation_error secret_expectation secret_finding
      );
      errors = concatLists [
        secret_errors
        boot_errors
        (concatMap pool_errors pool_names)
        (file_system_errors partition_file_systems)
        (file_system_errors volume_file_systems)
        (concatMap subpool_error (attrNames subpools))
        unlocking_errors
      ];
    in
    {
      inherit errors;
      interface.storage =
        if errors == [ ] then writeText "storage.json" (toJSON document) else null;
    };
in
adapter {
  port = ports.system.storage.disks;
  name = "device";
  implementation = device;
}
