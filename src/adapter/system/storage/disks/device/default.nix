{ cymenixos, ... }:
let
  inherit (cymenixos.type) realizations;
  bootloader_channel = cymenixos.linux.structures.channels.bootloader;
  bootloader_work =
    dependencies: (builtins.head dependencies.realizations.bootloader).value;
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
    genList
    hasAttr
    isString
    length
    mapAttrs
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
    kind: location: interface:
    optional (interface.installation == null) (
      installation_error (installation_expectation kind) "the ${kind} ${location}"
    );
  partition_location = pool_name: record: "${pool_name}.${record.name}";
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
        disks
        partition_file_systems
        volume_file_systems
        ;
      bootloader = bootloader_work dependencies;
      pool_names = attrNames pools;
      unlocking_presence = unlocking != null;
      disk_document = role: {
        inherit role;
        inherit (disks.entries.${role}) serial namespace;
      };
      opening_document = opened_device: {
        mapper_name = baseNameOf opened_device.path;
        device = opened_device.path;
      };
      opening_documents =
        location:
        if unlocking_presence then
          map opening_document (unlocking.devices.${location} or [ ])
        else
          [ ];
      shrinkage_tool =
        file_system:
        if installed_file_system file_system then
          file_system.installation.shrinkage or null
        else
          null;
      volume_document =
        location: subpool: name:
        let
          volume_location = "${location}.${name}";
          file_system = volume_file_systems.${volume_location} or null;
        in
        {
          inherit name;
          device = subpool.devices.${name}.path;
          tools = tools (subpool.installation.volumes.${name} or { });
          openings = opening_documents volume_location;
          subpool = subpool_documents.${volume_location} or null;
          file_system =
            if installed_file_system file_system then
              file_system_document "first" file_system
            else
              null;
          shrinkage = shrinkage_tool file_system;
        };
      subpool_document = location: subpool: {
        tools = tools subpool.installation;
        volumes = map (volume_document location subpool) (attrNames subpool.devices);
      };
      subpool_documents = mapAttrs subpool_document subpools;
      partition_document =
        pool_name: pool: record:
        let
          location = partition_location pool_name record;
          owner_file_system = partition_file_systems.${location} or null;
          replication = if length pool.disks > 1 then "every" else "first";
          file_system =
            if installed_file_system owner_file_system then
              file_system_document replication owner_file_system
            else
              null;
        in
        {
          inherit (record) name index;
          openings = opening_documents location;
          subpool = subpool_documents.${location} or null;
          inherit file_system;
          shrinkage = shrinkage_tool owner_file_system;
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
            remote_unlock = (dependencies.endpoint or null) != null;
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
          inherit (bootloader.installation) disk boot_tree;
          efi_system =
            if bootloader.installation.efi_system == null then
              null
            else
              { inherit (bootloader.installation.efi_system) tree pool partition; };
          boot_mount_point = bootloader.files.mount_point;
        };
      };
      pool_errors =
        pool_name:
        let
          pool = pools.${pool_name};
          disk_absence = error.absence.disk {
            path = [ ];
            inherit pool_name;
          };
          table_expectation = "a pool whose adapter states its tables";
          table_absence = installation_error table_expectation "the pool ${pool_name}";
        in
        optional (pool.tables == { }) table_absence
        ++ optional (pool.disks == [ ]) disk_absence;
      file_system_errors =
        file_systems:
        let
          file_system_error =
            location: layer_absence "file system" location file_systems.${location};
        in
        concatMap file_system_error (attrNames file_systems);
      subpool_error = location: layer_absence "subpool" location subpools.${location};
      unlocking_requirement = unlocking_presence && unlocking.devices != { };
      unlocking_errors = optionals unlocking_requirement (
        layer_absence "unlocking" "of the machine" unlocking
      );
      boot_errors = optionals (root_pool != null) (
        cymenixos.storage.boot_errors {
          inherit pools bootloader;
          file_systems =
            attrValues partition_file_systems ++ attrValues volume_file_systems;
        }
      );
      renewal_errors = cymenixos.storage.renewal_errors {
        directory = "/usr/lib";
        file_systems =
          attrValues partition_file_systems ++ attrValues volume_file_systems;
        persisted_directories =
          if persistence == null then [ ] else persistence.directories;
      };
      boot_mount = bootloader.files.mount_point;
      mount_member =
        file_system:
        file_system.mount_point == boot_mount
        || any (subvolume: subvolume.mount_point == boot_mount) (
          attrValues (file_system.subvolumes or { })
        );
      boot_locations =
        filter (location: mount_member partition_file_systems.${location}) (
          attrNames partition_file_systems
        )
        ++ filter (location: mount_member volume_file_systems.${location}) (
          attrNames volume_file_systems
        );
      location_parts = location: filter isString (split "[.]" location);
      plaintext_presence =
        location:
        let
          parts = location_parts location;
          container_location = count: concatStringsSep "." (genList (elemAt parts) count);
          container_locations = genList (index: container_location (index + 2)) (
            length parts - 1
          );
          ciphertext_presence = container: hasAttr container unlocking.devices;
        in
        !(unlocking_presence && any ciphertext_presence container_locations);
      plaintext_locations = filter plaintext_presence boot_locations;
      plaintext_text = concatStringsSep ", " plaintext_locations;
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
        && plaintext_locations != [ ];
      secret_errors = optional secret_presence (
        installation_error secret_expectation secret_finding
      );
      errors = concatLists [
        secret_errors
        boot_errors
        renewal_errors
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
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.bootloader = realizations "bootloader" bootloader_channel;
  implementation = device;
}
