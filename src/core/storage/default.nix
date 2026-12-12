{ module_system, error }:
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
    genList
    hasAttr
    hashString
    isString
    length
    match
    replaceStrings
    split
    stringLength
    substring
    ;
  inherit (module_system)
    adapter
    contribution
    cost
    structure
    table
    type
    ;
  inherit (structure) field;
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
    type = field (type.option type.text) { default = null; };
    ownership = field partition_ownership { default = "system"; };
  };
  preservation = structure "preservation" {
    identifier = field type.text { cost = cost.installation; };
  };
  partition_place = structure "partition place" {
    pool = field type.text { cost = cost.installation; };
    partition = field type.text { cost = cost.installation; };
  };
  disk_place = structure "disk place" {
    pool = field type.text { cost = cost.installation; };
    partition = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
  };
  upper_letters = [
    "A"
    "B"
    "C"
    "D"
    "E"
    "F"
    "G"
    "H"
    "I"
    "J"
    "K"
    "L"
    "M"
    "N"
    "O"
    "P"
    "Q"
    "R"
    "S"
    "T"
    "U"
    "V"
    "W"
    "X"
    "Y"
    "Z"
  ];
  lower_letters = [
    "a"
    "b"
    "c"
    "d"
    "e"
    "f"
    "g"
    "h"
    "i"
    "j"
    "k"
    "l"
    "m"
    "n"
    "o"
    "p"
    "q"
    "r"
    "s"
    "t"
    "u"
    "v"
    "w"
    "x"
    "y"
    "z"
  ];
  lower_text = replaceStrings upper_letters lower_letters;
  partition_types = {
    gpt = {
      efi_system = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
      bios_boot = "21686148-6449-6e6f-744e-656564454649";
    };
    mbr = {
      efi_system = "ef";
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
    firmware_drivers = field (type.option (type.list type.text)) {
      default = [ ];
    };
    boot_device = field (type.option type.text) { default = null; };
  };
  partition_reference = type.enumeration [
    "identifier"
    "label"
  ];
  encryption = type.enumeration [
    "plaintext"
    "ciphertext"
  ];
  encrypted_copy = structure "encrypted copy" {
    role = field (type.option type.text) { default = null; };
    device = field block_device { };
  };
  encrypted_place = structure "encrypted place" {
    place = field (type.list type.text) { };
    copies = field (type.list encrypted_copy) { };
  };
  subvolume_mount = structure "subvolume mount" {
    mount_point = field type.text { };
  };
  growth_rule = structure "volume growth" {
    reserve = field type.text { };
    step = field type.text { };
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
  file_system_interface = structure "file system interface" {
    format = field type.text { };
    device = field type.text { };
    mount_point = field (type.option type.text) { default = null; };
    mount_plan = field (type.enumeration [
      "start"
      "initramfs"
    ]) { default = "start"; };
    subvolumes = field (type.map subvolume_mount) { default = { }; };
    pool_compatibility = field (type.option type.text) { default = null; };
    writer = field (type.option type.text) { default = null; };
    installation = field (type.option file_system_installation) {
      default = null;
    };
  };
  growth_status = {
    growth = 0;
    standstill = 3;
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
  step_name = step: step.name;
  mount_step_name =
    mount_point: if mount_point == "/" then "root" else "mount ${mount_point}";
  mount_order =
    steps:
    let
      names = map step_name steps;
      enclosing_names =
        step:
        let
          mount_points = match "mount (/.*)" step.name;
          ancestors =
            if mount_points == null then [ ] else ancestor_directories (head mount_points);
          ancestor_names = map mount_step_name ancestors;
          predecessors = step.predecessors or [ ];
          addition_presence = name: elem name names && !(elem name predecessors);
        in
        filter addition_presence ancestor_names;
      ordered_step =
        step:
        let
          additions = enclosing_names step;
        in
        if additions == [ ] then
          step
        else
          step // { predecessors = (step.predecessors or [ ]) ++ additions; };
    in
    map ordered_step steps;
  record_name = record: record.name;
  place_names = entry_path: map step_name entry_path;
  place_key = names: concatStringsSep "." names;
  mapper_name = names: concatStringsSep "-" names;
  copy_mapper_name = names: role: "${mapper_name names}--${role}";
  opened_device =
    names:
    let
      name = mapper_name names;
    in
    {
      path = "/dev/mapper/${name}";
      step = "unlocking ${name}";
      firmware_drivers = null;
    };
  subpool_step_name = names: "subpool ${place_key names}";
  volume_step_name = names: "volume ${place_key names}";
  file_system_label =
    { entries, entry_path }:
    let
      volume_presence = step: step.entry == "volume";
      volume_names = map step_name (filter volume_presence entry_path);
    in
    if volume_names == [ ] then entries.partition else mapper_name volume_names;
  container_device =
    {
      place,
      device,
      encryption,
    }:
    if encryption == "ciphertext" then opened_device place else device;
  partition_implementation =
    implementation: arguments:
    let
      inherit (arguments) entries dependencies;
      partition = dependencies.partitions.entries.${entries.partition};
      device = container_device {
        place = [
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
        place = place_names entry_path;
        device = dependencies.subpool.devices.${entries.volume};
        inherit (volume) encryption;
      };
    in
    implementation (arguments // { inherit device; });
  ciphertext_names =
    volumes:
    let
      ciphertext_presence = name: volumes.${name}.encryption == "ciphertext";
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
  subpool_implementation =
    { implementation, unlocking }:
    arguments:
    let
      inherit (arguments) entries entry_path dependencies;
      inherit (dependencies) enclosing;
      place = place_names entry_path;
      partition_name = elemAt place 1;
      partition = dependencies.partitions.entries.${partition_name};
      partition_step =
        if partition.encryption == "ciphertext" then
          (opened_device place).step
        else
          dependencies.pool.devices.${partition_name}.step;
      device_step =
        if length place > 2 then volume_step_name place else partition_step;
      partition_device = container_device {
        inherit place;
        device = dependencies.pool.devices.${partition_name};
        inherit (partition) encryption;
      };
      enclosing_device = container_device {
        inherit place;
        device = enclosing.devices.${entries.volume};
        inherit (enclosing.volume_settings.${entries.volume}) encryption;
      };
      device =
        if length place <= 2 then
          partition_device
        else if enclosing == null then
          null
        else
          enclosing_device;
      volumes = dependencies.volumes.entries;
      outcome = implementation (
        arguments
        // {
          inherit place device_step device;
          step_name = subpool_step_name place;
        }
      );
      interface = outcome.interface // {
        volume_settings = volumes;
      };
      dataset_presence = interface.volume_kind == "dataset";
      volume_name_errors = name_errors (
        entry_placements "volumes" dependencies.volumes
      );
      kind_errors = if dataset_presence then dataset_errors volumes else [ ];
      errors = volume_name_errors ++ kind_errors;
      encrypted_names = ciphertext_names volumes;
      volume_place = name: {
        place = place ++ [ name ];
        copies = [ { device = interface.devices.${name}; } ];
      };
      unlocking_contribution = contribution unlocking {
        places = map volume_place encrypted_names;
      };
      unlocking_contributions =
        if encrypted_names == [ ] then [ ] else [ unlocking_contribution ];
      contributions = (outcome.contributions or [ ]) ++ unlocking_contributions;
      full_outcome = outcome // {
        inherit interface contributions;
      };
    in
    if errors == [ ] then full_outcome else error_outcome full_outcome errors;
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
  dash_presence = name: match ".*-.*" name != null;
  name_errors =
    placements:
    let
      name_error =
        placement:
        error.mismatch.mapper_name {
          inherit (placement) path;
          entry_name = placement.name;
        };
      dashed_presence = placement: dash_presence placement.name;
      dashed_placements = filter dashed_presence placements;
    in
    map name_error dashed_placements;
  entry_placement = level: name: {
    inherit name;
    path = [
      level
      name
    ];
  };
  entry_placements =
    level: collection:
    let
      collection_entries = if collection == null then { } else collection.entries;
    in
    map (entry_placement level) (attrNames collection_entries);
  pool_name_errors =
    arguments:
    let
      roles = arguments.node.disks;
      role_placement = position: {
        name = elemAt roles position;
        path = [
          "disks"
          position
        ];
      };
      pool_placement = {
        name = arguments.entries.pool;
        path = [ ];
      };
      partitions = arguments.dependencies.partitions or null;
    in
    name_errors (
      [ pool_placement ]
      ++ entry_placements "partitions" partitions
      ++ genList role_placement (length roles)
    );
  pool_implementation =
    { implementation, key }:
    arguments:
    let
      errors =
        pool_name_errors arguments
        ++ role_errors {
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
  volume_places =
    {
      places,
      place,
      name,
    }:
    let
      prefix = "${place}.";
      prefix_length = stringLength prefix;
      place_presence =
        key: substring 0 prefix_length key == prefix && last_name key == name;
    in
    filter place_presence places;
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
      partition_place = place_key [
        pool
        partition
      ];
      subpool = subpools.${partition_place} or null;
      subpool_volume_places =
        subpool_place:
        let
          volume_place = name: "${subpool_place}.${name}";
        in
        map volume_place (attrNames subpools.${subpool_place}.devices);
      places = concatMap subpool_volume_places (attrNames subpools);
      matches = volume_places {
        inherit places;
        place = partition_place;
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
        places = matches;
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
          rule.step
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
              arguments = [ opening.mapper_name ];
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
      place = place_names entry_path;
      ciphertext_presence = volume.encryption == "ciphertext";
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
            mapper_name = mapper_name place;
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
      growth_contributions = growth.contributions {
        name = mapper_name place;
        inherit layers;
        sources = [ device.path ];
        inherit (rule) reserve;
        measure.device = device.path;
      };
      contributions = (outcome.contributions or [ ]) ++ growth_contributions;
      outcome_errors = outcome.errors or [ ];
      dataset_presence = subpool.volume_kind == "dataset";
    in
    if rule == null || dataset_presence || outcome_errors != [ ] then
      outcome
    else if errors != [ ] then
      error_outcome outcome errors
    else
      outcome // { inherit contributions; };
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
      declaration_receivers = declaration.receivers or [ ];
      receiver_key = receiver: receiver.key;
      declaration_keys = map receiver_key declaration_receivers;
      receiver_absence = receiver: !(elem receiver.key declaration_keys);
    in
    adapter (
      declaration
      // {
        inherit port name;
        receivers = declaration_receivers ++ filter receiver_absence growth.receivers;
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
  structures = {
    inherit
      partition_ownership
      partition_table
      partition_record
      partition_place
      disk_place
      preservation
      partition_reference
      block_device
      encryption
      encrypted_place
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
    partition = partition_implementation;
    volume = volume_implementation;
    subpool = subpool_implementation;
    pool = pool_implementation;
  };
  file_system_adapter = {
    partition = partition_file_system_adapter;
    volume = volume_file_system_adapter;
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
      place_errors =
        {
          place,
          type_name,
          gap_admission,
        }:
        let
          pool_name = place.pool;
          pool = pools.${pool_name} or null;
          partition_name = place.partition;
          stated_records =
            if pool == null || partition_name == null then
              [ ]
            else
              filter (record: record.name == partition_name) pool.partitions;
          record = head (stated_records ++ [ null ]);
          expected_type = partition_types.${pool.table}.${type_name} or null;
          stated_type = if record == null then null else record.type;
          type_presence =
            stated_type != null
            && expected_type != null
            && lower_text stated_type == expected_type;
          absence_error = error.absence.boot_partition {
            path = [ ];
            inherit pool_name;
            partition_name = if partition_name == null then "none" else partition_name;
          };
          type_error = error.mismatch.type {
            path = [ ];
            expectation =
              "the partition ${partition_name} of the pool ${pool_name} "
              + "stating the type of an ${type_name} partition of its table";
            finding = if stated_type == null then "no type" else "the type ${stated_type}";
          };
          gap_error = error.mismatch.type {
            path = [ ];
            expectation =
              "a BIOS boot partition of the pool ${pool_name}, "
              + "since only a table mbr keeps the boot code in its gap";
            finding = "no partition";
          };
        in
        if pool == null then
          [ absence_error ]
        else if partition_name == null then
          (if gap_admission && pool.table == "mbr" then [ ] else [ gap_error ])
        else if record == null then
          [ absence_error ]
        else if type_presence then
          [ ]
        else
          [ type_error ];
      system_errors =
        if installation.efi_system == null then
          [ ]
        else
          place_errors {
            place = installation.efi_system;
            type_name = "efi_system";
            gap_admission = false;
          };
      disk_errors =
        if installation.disk == null then
          [ ]
        else
          place_errors {
            place = installation.disk;
            type_name = "bios_boot";
            gap_admission = true;
          };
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
  inherit partition_types;
  place_mount_point =
    { place, file_systems }:
    let
      place_presence =
        file_system:
        (file_system.entries.pool or null) == place.pool
        && (file_system.entries.partition or null) == place.partition
        && !(file_system.entries ? volume);
      place_file_systems = filter place_presence file_systems;
    in
    if place_file_systems == [ ] then
      null
    else
      (head place_file_systems).mount_point;
  identifiers = {
    partition = partition_identifier;
    disk = disk_identifier;
    signature = disk_signature;
  };
  inherit
    ancestor_directories
    container_device
    copy_mapper_name
    device_retry
    error_outcome
    file_system_label
    growth_chain
    growth_errors
    growth_status
    installation_status
    mapper_name
    mount_order
    mount_step_name
    opened_device
    place_key
    place_names
    root_errors
    size_errors
    subpool_step_name
    volume_places
    volume_step_name
    ;
}
