{ cymenixos }:
let
  inherit (builtins)
    attrNames
    elemAt
    filter
    genList
    head
    length
    listToAttrs
    match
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
  type_patterns = {
    gpt = "[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}";
    mbr = "[0-9A-Fa-f]{1,2}";
  };
  type_expectations = {
    gpt = "the type GUID of the partition, such as c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
    mbr = "the type byte of the partition in hexadecimal, such as 83";
  };
  partition_errors =
    {
      table,
      roles,
      names,
      partitions,
      records,
    }:
    let
      foreign_presence = name: partitions.${name}.preservation != null;
      foreign_names = filter foreign_presence names;
      type_conformity =
        name:
        let
          stated_type = partitions.${name}.type;
        in
        stated_type != null && match type_patterns.${table} stated_type != null;
      type_error =
        name:
        error.mismatch.type {
          path = [
            "partitions"
            name
            "type"
          ];
          expectation = type_expectations.${table};
          finding =
            if partitions.${name}.type == null then "no type" else partitions.${name}.type;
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
      type_errors = map type_error (filter (name: !(type_conformity name)) names);
    in
    cymenixos.storage.size_errors records
    ++ type_errors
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
      owner_record =
        name:
        let
          partition = partitions.${name};
          foreign = partition.preservation != null;
        in
        {
          inherit name;
          inherit (partition) position size type;
          ownership = if foreign then "foreign" else "system";
        };
      ordered_records = sort position_order (map owner_record names);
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
        inherit (record) name type size;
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
        }
        ++ extra_errors node;
    in
    {
      inherit errors;
      interface = {
        inherit (node) disks;
        inherit table devices;
        partitions = records;
        tables = listToAttrs (map table_entry roles);
      };
      contributions = unlocking_contributions;
    };
in
{
  inherit outcome;
}
