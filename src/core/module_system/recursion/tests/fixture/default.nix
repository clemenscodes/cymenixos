{ module_system }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    groupBy
    mapAttrs
    ;
  inherit (module_system)
    adapter
    cardinality
    cost
    error
    port
    recursion
    structure
    type
    ;
  inherit (structure) field;
  inherit (tree) ports;
  inherit (ports.system.storage) pools mounts;
  inherit (pools) partitions;
  inherit (partitions) subpool;
  inherit (subpool) volumes;
  directory = declaration: children: {
    inherit declaration children;
    description = null;
  };
  scope = directory null;
  step_name = step: step.name;
  path_text = entry_path: concatStringsSep "." (map step_name entry_path);
  text_list = type.list type.text;
  enclosure_path = enclosure: if enclosure == null then null else enclosure.path;
  name_interface = structure "name interface" { name = field type.text { }; };
  mounts_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.activation;
    dependencies.file_systems = type.map (type.adapter volumes.filesystem);
    interface = structure "mounts interface" {
      file_systems = field (type.map type.text) { };
      labels = field text_list { };
    };
  };
  mount = structure "mount" { label = field type.text { }; };
  volume_offer = structure "volume offer" { volume = field type.text { }; };
  file_system_note = structure "file system note" { note = field type.text { }; };
  fstab = adapter {
    port = mounts;
    name = "fstab";
    kernel_interfaces = [ "fixture_system" ];
    dependencies.realizations.mounts = type.realizations "mounts" mount;
    implementation =
      { dependencies, ... }:
      let
        file_system_label = _: file_system: file_system.label;
        mount_label = offer: offer.value.label;
      in
      {
        interface = {
          file_systems = mapAttrs file_system_label dependencies.file_systems;
          labels = map mount_label dependencies.realizations.mounts;
        };
      };
  };
  pools_port = port {
    adapters = cardinality.multiple "pool";
    adapter_cost = cost.installation;
    interface = name_interface;
  };
  gpt = adapter {
    port = pools;
    name = "gpt";
    kernel_interfaces = [ "fixture_system" ];
    realizations = [ "notes" ];
    implementation =
      { entries, ... }:
      {
        interface = {
          name = entries.pool;
          realization.notes.entries.root = {
            note = "innermost root";
          };
        };
      };
  };
  partitions_port = port {
    adapters = cardinality.multiple "partition";
    adapter_cost = cost.installation;
    interface = name_interface;
  };
  plain = adapter {
    port = partitions;
    name = "plain";
    implementation =
      { entries, ... }:
      {
        interface.name = entries.partition;
      };
  };
  subpool_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.installation;
    dependencies = {
      volumes = type.collection subpool.volumes;
      enclosing = type.enclosing subpool;
    };
    interface = structure "subpool interface" {
      path = field type.text { };
      volumes = field text_list { };
      offers = field (type.map text_list) { };
      enclosure = field (type.option type.text) { default = null; };
    };
  };
  lvm = adapter {
    port = subpool;
    name = "lvm";
    kernel_interfaces = [ "fixture_system" ];
    dependencies.realizations.volumes = type.realizations "volumes" volume_offer;
    implementation =
      { dependencies, entry_path, ... }:
      let
        offer_volume = offer: offer.value.volume;
        offer_volumes = _: offers: map offer_volume offers;
        volume_name = offer: offer.entry_names.volume;
        volume_offers = groupBy volume_name dependencies.realizations.volumes;
      in
      {
        interface = {
          path = path_text entry_path;
          volumes = attrNames dependencies.volumes.entries;
          offers = mapAttrs offer_volumes volume_offers;
          enclosure = enclosure_path dependencies.enclosing;
        };
      };
  };
  volumes_port = port {
    adapters = cardinality.multiple "volume";
    adapter_cost = cost.installation;
    dependencies = {
      partition = type.adapter partitions;
      enclosing = type.enclosing volumes;
    };
    settings = structure "volume" {
      size = field (type.option type.integer) { default = null; };
    };
    interface = structure "volume interface" {
      path = field type.text { };
      partition = field type.text { };
      enclosure = field (type.option type.text) { default = null; };
    };
  };
  linear = adapter {
    port = volumes;
    name = "linear";
    kernel_interfaces = [ "fixture_system" ];
    realizations = [ "volumes" ];
    implementation =
      {
        dependencies,
        entries,
        entry_path,
        ...
      }:
      {
        interface = {
          path = path_text entry_path;
          partition = dependencies.partition.name;
          enclosure = enclosure_path dependencies.enclosing;
          realization.volumes = [ { inherit (entries) volume; } ];
        };
      };
  };
  filesystem_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.installation;
    dependencies.volume = type.adapter volumes;
    settings = structure "file system" {
      label = field (type.option type.text) { default = null; };
    };
    interface = structure "file system interface" {
      label = field type.text { };
      notes = field text_list { };
    };
  };
  ext4 = adapter {
    port = volumes.filesystem;
    name = "ext4";
    kernel_interfaces = [ "fixture_system" ];
    realizations = [ "mounts" ];
    dependencies.realizations.notes = type.realizations "notes" file_system_note;
    implementation =
      {
        node,
        dependencies,
        ...
      }:
      let
        label = if node.label == null then dependencies.volume.path else node.label;
        note_text = offer: offer.value.note;
        label_errors =
          if label == "broken" then
            [
              (error.mismatch.type {
                path = [ "label" ];
                expectation = "a label of a volume";
                finding = label;
              })
            ]
          else
            [ ];
      in
      {
        interface = {
          inherit label;
          notes = map note_text dependencies.realizations.notes;
          realization.mounts = [ { inherit label; } ];
        };
        errors = label_errors;
      };
  };
  root = scope {
    system = scope {
      storage = scope {
        mounts = directory mounts_port { fstab = directory fstab { }; };
        pools = directory pools_port {
          gpt = directory gpt { };
          partitions = directory partitions_port {
            plain = directory plain { };
            subpool = directory subpool_port {
              lvm = directory lvm { };
              volumes = directory volumes_port {
                linear = directory linear { };
                filesystem = directory filesystem_port {
                  ext4 = directory ext4 { };
                };
                subpool = directory (recursion subpool) { };
              };
            };
          };
        };
      };
    };
  };
  tree = module_system.tree root;
  volume = children: { adapter = "linear"; } // children;
  file_system.filesystem.adapter = "ext4";
  lvm_subpool = volume_entries: {
    adapter = "lvm";
    volumes = volume_entries;
  };
  tip = volume file_system;
  leaf = volume (file_system // { subpool = lvm_subpool { inherit tip; }; });
  inner_root = volume (
    file_system // { subpool = lvm_subpool { inherit leaf; }; }
  );
  vault = volume (
    file_system // { subpool = lvm_subpool { root = inner_root; }; }
  );
  outer_root = volume file_system;
in
{
  inherit
    directory
    scope
    tree
    pools_port
    volumes_port
    subpool_port
    ;
  machine.system.storage = {
    mounts.adapter = "fstab";
    pools.system = {
      adapter = "gpt";
      partitions.disk = {
        adapter = "plain";
        subpool = lvm_subpool {
          root = outer_root;
          inherit vault;
        };
      };
    };
  };
}
