{ cymenixos }:
let
  inherit (builtins)
    attrNames
    elem
    elemAt
    filter
    genList
    head
    length
    listToAttrs
    sort
    toJSON
    toString
    ;
  inherit (cymenixos)
    contribution
    error
    packages
    ports
    ;
  inherit (packages) lib;
  inherit (lib)
    concatMap
    optional
    optionals
    ;
  declarations = cymenixos.linux.file_system_declarations { inherit cymenixos; };
  device_paths = {
    identifier = record: "PARTUUID=${record.identifier}";
    label = record: "PARTLABEL=${record.name}";
  };
  copy_paths = {
    identifier = copy: "/dev/disk/by-partuuid/${copy.identifier}";
    label = copy: "/dev/disk/by-partlabel/${copy.name}";
  };
  system_partition_options = [ "umask=0077" ];
  record_name = record: record.name;
  position_order =
    left: right:
    if left.position == right.position then
      left.name < right.name
    else
      left.position < right.position;
  numberings = {
    gpt = count: genList (index: index + 1) count;
    mbr =
      count:
      if count <= 4 then
        genList (index: index + 1) count
      else
        [
          1
          2
          3
        ]
        ++ genList (index: index + 5) (count - 3);
  };
  partition_errors =
    {
      table,
      roles,
      firmware_names,
      names,
      partitions,
      records,
    }:
    let
      foreign_presence = name: partitions.${name}.preservation != null;
      foreign_names = filter foreign_presence names;
      collision_presence = name: elem name firmware_names;
      collision_error =
        name:
        error.mismatch.type {
          path = [
            "partitions"
            name
          ];
          expectation = "a partition name other than those its firmware adds";
          finding = name;
        };
      foreign_error =
        expectation: finding: name:
        error.mismatch.type {
          path = [
            "partitions"
            name
            "preservation"
          ];
          inherit expectation finding;
        };
      table_expectation = "a pool gpt, since a table mbr renames foreign partitions";
      table_error = foreign_error table_expectation "a pool mbr";
      role_count = toString (length roles);
      span_error = foreign_error "a pool of a single disk" "a pool of ${role_count} disks";
      table_errors = optionals (table == "mbr") (map table_error foreign_names);
      span_errors = optionals (length roles > 1) (map span_error foreign_names);
    in
    cymenixos.storage.size_errors records
    ++ map collision_error (filter collision_presence names)
    ++ table_errors
    ++ span_errors;
  outcome =
    {
      table,
      identifiers,
      partition_reference,
      extra_errors,
    }:
    {
      node,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (entries) pool;
      roles = node.disks;
      partitions = dependencies.partitions.entries;
      names = attrNames partitions;
      firmware_partitions =
        if dependencies.firmware == null then [ ] else dependencies.firmware.partitions;
      foreign_system_presence =
        name: (partitions.${name}.preservation.kind or null) == "efi_system";
      foreign_system_names = filter foreign_system_presence names;
      firmware_presence =
        firmware_partition:
        let
          inherit (firmware_partition) kind;
        in
        !(table == "mbr" && kind == "bios_boot")
        && !(kind == "efi_system" && foreign_system_names != [ ]);
      kept_firmware_partitions = filter firmware_presence firmware_partitions;
      firmware_record = firmware_partition: {
        inherit (firmware_partition) name kind size;
        position = 0;
        ownership = "system";
      };
      owner_record =
        name:
        let
          partition = partitions.${name};
          foreign = partition.preservation != null;
        in
        {
          inherit name;
          inherit (partition) position size;
          kind = if foreign then partition.preservation.kind else "data";
          ownership = if foreign then "foreign" else "system";
        };
      owner_records = sort position_order (map owner_record names);
      ordered_records = map firmware_record kept_firmware_partitions ++ owner_records;
      numbers = numberings.${table} (length ordered_records);
      serial = role: dependencies.disks.entries.${role}.serial or role;
      role_identifier =
        record: number: role:
        if record.ownership == "foreign" then
          partitions.${record.name}.preservation.identifier
        else
          identifiers.partition {
            serial = serial role;
            inherit pool number;
            partition = record.name;
          };
      full_record =
        position:
        let
          record = elemAt ordered_records position;
          number = elemAt numbers position;
          role_entry = role: {
            name = role;
            value = role_identifier record number role;
          };
          role_identifiers = listToAttrs (map role_entry roles);
        in
        record
        // {
          inherit number;
          identifiers = role_identifiers;
          identifier = if roles == [ ] then "" else role_identifiers.${head roles};
        };
      records = genList full_record (length ordered_records);
      record_entry = record: {
        inherit (record) name;
        value = record;
      };
      record_table = listToAttrs (map record_entry records);
      device = record: {
        inherit (record) name;
        value = {
          path = device_paths.${partition_reference} record;
          step = null;
          firmware_drivers = [ ];
        };
      };
      devices = listToAttrs (map device records);
      system_partition_presence =
        firmware_partition: firmware_partition.kind == "efi_system";
      firmware_file_system = firmware_partition: firmware_partition.file_system;
      system_file_systems = map firmware_file_system (
        filter system_partition_presence firmware_partitions
      );
      system_file_system = head (system_file_systems ++ [ null ]);
      firmware_descriptor = firmware_partition: {
        inherit (firmware_partition) name file_system;
      };
      foreign_descriptor = name: {
        inherit name;
        file_system = system_file_system;
      };
      descriptor_presence = descriptor: descriptor.file_system != null;
      descriptors = filter descriptor_presence (
        map firmware_descriptor kept_firmware_partitions
        ++ map foreign_descriptor foreign_system_names
      );
      file_system_outcome =
        descriptor:
        let
          declaration = declarations.${descriptor.file_system.format};
        in
        declaration.implementation {
          node = {
            inherit (descriptor.file_system) mount_point;
            options = system_partition_options;
          };
          device = devices.${descriptor.name};
          entries = {
            inherit pool;
            partition = descriptor.name;
          };
          entry_path = [
            {
              entry = "pool";
              name = pool;
            }
            {
              entry = "partition";
              inherit (descriptor) name;
            }
          ];
        };
      file_system_entry = descriptor: {
        inherit (descriptor) name;
        value = file_system_outcome descriptor;
      };
      file_system_outcomes = listToAttrs (map file_system_entry descriptors);
      file_system_names = attrNames file_system_outcomes;
      file_system_interface = name: file_system_outcomes.${name}.interface;
      file_system_interface_entry = name: {
        inherit name;
        value = file_system_interface name;
      };
      file_system_contributions =
        name: file_system_outcomes.${name}.contributions or [ ];
      file_system_errors = name: file_system_outcomes.${name}.errors or [ ];
      ciphertext_presence = name: partitions.${name}.encryption == "ciphertext";
      encrypted_copy =
        name: role:
        let
          copy = {
            inherit name;
            identifier = record_table.${name}.identifiers.${role};
          };
        in
        {
          inherit role;
          device = {
            path = copy_paths.${partition_reference} copy;
            step = null;
          };
        };
      encrypted_place = name: {
        place = [
          pool
          name
        ];
        copies = map (encrypted_copy name) roles;
      };
      encrypted_places = map encrypted_place (filter ciphertext_presence names);
      unlocking_contributions = optional (encrypted_places != [ ]) (
        contribution ports.system.storage.unlocking {
          places = encrypted_places;
        }
      );
      description_record = role: record: {
        inherit (record) name kind size;
        identifier = record.identifiers.${role};
        preservation = if record.ownership == "foreign" then "foreign" else "creation";
      };
      description =
        role:
        toJSON {
          inherit table;
          reference = partition_reference;
          identifier = identifiers.disk {
            serial = serial role;
            inherit pool;
          };
          partitions = map (description_record role) records;
        };
      table_entry = role: {
        name = role;
        value = description role;
      };
      errors =
        partition_errors {
          inherit
            table
            roles
            names
            partitions
            records
            ;
          firmware_names = map record_name kept_firmware_partitions;
        }
        ++ extra_errors node
        ++ concatMap file_system_errors file_system_names;
    in
    {
      inherit errors;
      interface = {
        inherit (node) disks;
        inherit table devices;
        partitions = records;
        file_systems = listToAttrs (map file_system_interface_entry file_system_names);
        tables = listToAttrs (map table_entry roles);
      };
      contributions =
        unlocking_contributions
        ++ concatMap file_system_contributions file_system_names;
    };
in
{
  inherit outcome;

}
