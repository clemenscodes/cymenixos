{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    hasAttr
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
    error
    packages
    ;
  inherit (packages) lib;
  inherit (lib)
    optional
    optionals
    ;
  device_paths = {
    identifier = record: "PARTUUID=${record.identifier}";
    label = record: "PARTLABEL=${record.name}";
  };
  copy_paths = {
    identifier = copy: "/dev/disk/by-partuuid/${copy.identifier}";
    label = copy: "/dev/disk/by-partlabel/${copy.name}";
  };
  position_order =
    left: right:
    if left.position == right.position then
      left.name < right.name
    else
      left.position < right.position;
  index_lists = {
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
      types,
      roles,
      names,
      partitions,
      records,
      boot_kinds,
      boot_code_gap,
      gap_locations,
    }:
    let
      foreign_presence = name: partitions.${name}.preservation != null;
      foreign_names = filter foreign_presence names;
      type_names = concatStringsSep " or " (attrNames types);
      boot_names = attrNames boot_kinds;
      type_presence = name: hasAttr boot_kinds.${name} types;
      partition_type_error =
        name:
        error.mismatch.type {
          path = [
            "partitions"
            name
          ];
          expectation = "a partition of a type the table ${table} records, ${type_names}";
          finding = "the ${boot_kinds.${name}} partition the bootloader names";
        };
      gap_error = error.mismatch.type {
        path = [ "partitions" ];
        expectation =
          "a BIOS boot partition the bootloader names, "
          + "since the table ${table} retains no boot code in its gap";
        finding = "no partition";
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
      type_absence = name: !(type_presence name);
      type_errors = map partition_type_error (filter type_absence boot_names);
      gap_errors = optional (gap_locations != [ ] && !boot_code_gap) gap_error;
    in
    cymenixos.storage.size_errors records
    ++ type_errors
    ++ gap_errors
    ++ table_errors
    ++ span_errors;
  outcome =
    {
      table,
      types,
      boot_code_gap,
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
      boot_locations = cymenixos.linux.offer_values dependencies.realizations.boot_partitions;
      pool_location_presence = location: location != null && location.pool == pool;
      named_locations =
        kind:
        filter pool_location_presence (
          map (boot_location: boot_location.${kind}) boot_locations
        );
      stated_partition_presence =
        location: location.partition != null && elem location.partition names;
      kind_entry = kind: location: {
        name = location.partition;
        value = kind;
      };
      kind_entries =
        kind:
        map (kind_entry kind) (filter stated_partition_presence (named_locations kind));
      boot_kinds = listToAttrs (
        kind_entries "bios_boot" ++ kind_entries "efi_system"
      );
      gap_locations = filter (location: location.partition == null) (
        named_locations "bios_boot"
      );
      partition_kind = name: boot_kinds.${name} or "data";
      owner_record =
        name:
        let
          partition = partitions.${name};
          foreign = partition.preservation != null;
        in
        {
          inherit name;
          inherit (partition) position size;
          ownership = if foreign then "foreign" else "system";
        };
      ordered_records = sort position_order (map owner_record names);
      indices = index_lists.${table} (length ordered_records);
      serial = role: dependencies.disks.entries.${role}.serial or role;
      role_identifier =
        record: index: role:
        if record.ownership == "foreign" then
          partitions.${record.name}.preservation.identifier
        else
          identifiers.partition {
            serial = serial role;
            inherit pool index;
            partition = record.name;
          };
      full_record =
        position:
        let
          record = elemAt ordered_records position;
          index = elemAt indices position;
          role_entry = role: {
            name = role;
            value = role_identifier record index role;
          };
          role_identifiers = listToAttrs (map role_entry roles);
        in
        record
        // {
          inherit index;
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
          firmware_drivers = [ ];
        };
      };
      devices = listToAttrs (map device records);
      ciphertext_presence = name: partitions.${name}.encryption;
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
          device.path = copy_paths.${partition_reference} copy;
        };
      encrypted_location = name: {
        location = [
          pool
          name
        ];
        copies = map (encrypted_copy name) roles;
      };
      encrypted_locations = map encrypted_location (filter ciphertext_presence names);
      unlocking_realization = optional (encrypted_locations != [ ]) {
        locations = encrypted_locations;
      };
      description_record = role: record: {
        inherit (record) name size;
        type = types.${partition_kind record.name};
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
            types
            roles
            names
            partitions
            records
            boot_kinds
            boot_code_gap
            gap_locations
            ;
        }
        ++ extra_errors node;
    in
    {
      inherit errors;
      interface = {
        inherit (node) disks;
        inherit devices;
        partitions = records;
        tables = listToAttrs (map table_entry roles);
        realization.unlocking = unlocking_realization;
      };
    };
in
cymenixos.family {
  inherit outcome;
  realizations = [ "unlocking" ];
}
