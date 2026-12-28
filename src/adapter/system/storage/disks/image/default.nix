{ cymenixos, ... }:
let
  inherit (cymenixos.type) realizations;
  bootloader_channel = cymenixos.linux.structures.channels.bootloader;
  bootloader_work =
    dependencies: (builtins.head dependencies.realizations.bootloader).value;
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    filter
    fromJSON
    hasAttr
    head
    sort
    stringLength
    toString
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    table
    ;
  inherit (packages) callPackage lib writeText;
  inherit (lib)
    concatMapStrings
    optional
    optionalString
    ;
  image_writer = cymenixos.tree.families."system/storage/disks/image_writer";
  type_mismatch = error.mismatch.type;
  disk_file = "disk.raw";
  early_archive_file = "early_files.cpio";
  adapter_path = [ "adapter" ];
  named_records =
    pool: name: filter (record: record.name == name) pool.partitions;
  partition_selection =
    record: "--noheadings --nr ${toString record.index} ${disk_file}";
  format_error =
    file_system:
    type_mismatch {
      path = adapter_path;
      expectation = "a root file system that states its writer";
      finding = file_system.format;
    };
  container_error =
    expectation: finding:
    type_mismatch {
      path = adapter_path;
      inherit expectation finding;
    };
  subpool_writer_expectation = "a subpool of the root that states its writer";
  subpool_writer_finding = "a subpool its adapter cannot write without a running kernel";
  subpool_writer_error = container_error subpool_writer_expectation subpool_writer_finding;
  volume_excess_error =
    stated_root:
    let
      volume_names = attrNames stated_root.subpool.devices;
      volume_text = concatStringsSep ", " volume_names;
    in
    container_error "a subpool whose only volume is the root" (
      "the volumes " + volume_text
    );
  unlocking_writer_expectation = "an unlocking of the root partition that states its writer";
  unlocking_writer_finding = "an unlocking its adapter cannot write without a running kernel";
  unlocking_writer_error = container_error unlocking_writer_expectation unlocking_writer_finding;
  key_source_expectation = "an unlocking whose policy names a factor read from a file";
  key_source_finding = "a policy whose factors no writer of a disk can fill";
  key_source_error = container_error key_source_expectation key_source_finding;
  container_errors =
    stated_root:
    let
      inherit (stated_root) subpool encryption;
      subpool_presence = stated_root.volume != null;
      encryption_presence = encryption != null;
      writer_absence = encryption_presence && encryption.writer == null;
      key_source_absence =
        encryption_presence && !writer_absence && encryption.writer.key_source == null;
      subpool_errors =
        if !subpool_presence || subpool == null then
          [ ]
        else if subpool.writer == null then
          [ subpool_writer_error ]
        else if attrNames subpool.devices != [ stated_root.volume ] then
          [ (volume_excess_error stated_root) ]
        else
          [ ];
    in
    subpool_errors
    ++ optional writer_absence unlocking_writer_error
    ++ optional key_source_absence key_source_error;
  key_text = writer: ''
    head --bytes 64 /dev/urandom > unlocking.key
    install -D --mode 0400 unlocking.key "$root${writer.key_source}"
  '';
  encryption_text = writer: ''
    passphrase_file="''${4-}"
    echo "disk-writer: encrypting partition"
    truncate --size "$partition_bytes" content.raw
    ${writer.program} content.raw unlocking.key "$passphrase_file"
    rm unlocking.key
    echo "disk-writer: partition encrypted (''${SECONDS}s)"
  '';
  subpool_text =
    {
      stated_root,
      writer,
    }:
    ''
      volume_bytes=$((content_bytes - ${toString writer.overhead}))
      echo "disk-writer: writing file system"
      truncate --size "$volume_bytes" volume.raw
      fakeroot -- ${stated_root.file_system.writer} "$root" volume.raw
      truncate --size "$content_bytes" content.raw
      ${writer.program} content.raw ${stated_root.volume} volume.raw
      rm volume.raw
    '';
  partition_text = stated_root: ''
    echo "disk-writer: writing file system"
    truncate --size "$content_bytes" content.raw
    fakeroot -- ${stated_root.file_system.writer} "$root" content.raw
  '';
  early_archive_text = early_archive: ''
    ${early_archive.writer} "$root"
    cp "$root${early_archive.path}" ${early_archive_file}
  '';
  preparation_text = ''
    preparation_program="''${5-}"
    if [ -n "$preparation_program" ]; then
      "$preparation_program" "$root"
    fi
  '';
  tree_text = tree: mount_point: ''
    mkdir --parents "$root${mount_point}"
    cp --recursive --no-preserve=mode,ownership ${tree}/. "$root${mount_point}/"
  '';
  extra_text = extra: ''
    echo "disk-writer: writing ${extra.mount_point}"
    extra_start=$(partx --show --output START ${partition_selection extra.record})
    extra_sectors=$(partx --show --output SECTORS ${partition_selection extra.record})
    mkdir --parents "$root${extra.mount_point}"
    mv "$root${extra.mount_point}" extra_tree
    mkdir "$root${extra.mount_point}"
    truncate --size "$((extra_sectors * 512))" extra.raw
    fakeroot -- ${extra.writer} extra_tree extra.raw
    dd if=extra.raw of=${disk_file} bs=1M oflag=seek_bytes seek="$((extra_start * 512))" \
      conv=notrunc,sparse status=none
    chmod --recursive u+w extra_tree
    rm --recursive extra_tree extra.raw
  '';
  mount_depth_order =
    left: right: stringLength left.mount_point > stringLength right.mount_point;
  extra_file_systems =
    { stated_root, dependencies }:
    let
      inherit (stated_root) pool pool_name;
      inherit (dependencies) partition_file_systems subpools unlocking;
      owner_location = record: "${pool_name}.${record.name}";
      encrypted_presence =
        record: unlocking != null && hasAttr (owner_location record) unlocking.devices;
      owner_presence =
        record:
        let
          file_system = partition_file_systems.${owner_location record} or null;
        in
        record.ownership == "system"
        && record.name != stated_root.partition_name
        && !(hasAttr (owner_location record) subpools)
        && !(encrypted_presence record)
        && file_system != null
        && file_system.mount_point != null
        && file_system.writer != null;
      owner_extra = record: {
        inherit record;
        inherit (partition_file_systems.${owner_location record}) mount_point writer;
      };
      owner_extras = map owner_extra (filter owner_presence pool.partitions);
    in
    sort mount_depth_order owner_extras;
  boot_code_text =
    {
      pool,
      pool_name,
      installation,
    }:
    let
      bios_records =
        if installation == null || installation.partition == null then
          [ ]
        else
          named_records pool installation.partition;
      record = head bios_records;
      partition_commands = ''
        core_start=$(partx --show --output START ${partition_selection record})
        core_sectors=$(partx --show --output SECTORS ${partition_selection record})
        ${installation.tool} ${disk_file} "$core_start" "$core_sectors" ${toString record.index}
      '';
      gap_commands = ''
        first_start=$(partx --show --output START --noheadings --nr 1 ${disk_file})
        ${installation.tool} ${disk_file} 1 "$((first_start - 1))" ""
      '';
    in
    if installation == null || installation.pool != pool_name then
      ""
    else if bios_records != [ ] then
      partition_commands
    else
      gap_commands;
  format_text =
    {
      stated_root,
      dependencies,
    }:
    let
      bootloader = bootloader_work dependencies;
      inherit (stated_root) pool encryption subpool;
      inherit (bootloader) installation files;
      role = head pool.disks;
      encryption_writer = if encryption == null then null else encryption.writer;
      overhead = if encryption_writer == null then 0 else encryption_writer.overhead;
      root_selection = partition_selection stated_root.partition;
      table_description = fromJSON pool.tables.${role};
      root_location_text =
        if table_description.partitions == [ ] then
          ''
            root_start=0
            root_sectors=$(($(stat --format %s ${disk_file}) / 512))
          ''
        else
          ''
            root_start=$(partx --show --output START ${root_selection})
            root_sectors=$(partx --show --output SECTORS ${root_selection})
          '';
      system_code = installation.efi_system;
      system_tree_texts = optionalString (
        system_code != null && system_code.pool == stated_root.pool_name
      ) (tree_text system_code.tree system_code.mount_point);
      boot_tree_text = optionalString (installation.boot_tree != null) (
        tree_text installation.boot_tree files.mount_point
      );
      extra_texts = concatMapStrings extra_text (extra_file_systems {
        inherit stated_root dependencies;
      });
      content_commands =
        if subpool == null then
          partition_text stated_root
        else
          subpool_text {
            inherit stated_root;
            inherit (subpool) writer;
          };
    in
    ''
      size="$2"
      rm --force ${disk_file}
      truncate --size "$size" ${disk_file}
      cymenixos table ${writeText "table.json" pool.tables.${role}} ${disk_file}
      ${root_location_text}partition_bytes=$((root_sectors * 512))
      content_bytes=$((partition_bytes - ${toString overhead}))
      ${optionalString (encryption_writer != null) (key_text encryption_writer)}${
        optionalString (bootloader.early_archive != null) (
          early_archive_text bootloader.early_archive
        )
      }${preparation_text}${system_tree_texts}${boot_tree_text}${extra_texts}${content_commands}${
        optionalString (encryption_writer != null) (encryption_text encryption_writer)
      }dd if=content.raw of=${disk_file} bs=1M oflag=seek_bytes seek="$((root_start * 512))" \
        conv=notrunc,sparse status=none
      ${
        boot_code_text {
          inherit pool;
          inherit (stated_root) pool_name;
          installation = installation.disk;
        }
      }rm content.raw
      chmod --recursive u+w "$root"
      rm --recursive "$root"
    '';
  writer_program =
    text:
    callPackage ./writer {
      inherit text;
      inherit (packages) cymenixos;
    };
  image =
    { dependencies, ... }:
    let
      inherit (dependencies)
        disks
        persistence
        partition_file_systems
        volume_file_systems
        ;
      bootloader = bootloader_work dependencies;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool pool_name file_system;
      format_errors = optional (file_system.writer == null) (
        format_error file_system
      );
      file_systems =
        attrValues partition_file_systems ++ attrValues volume_file_systems;
      errors = image_writer.errors {
        inherit stated_root format_errors;
        container_errors = container_errors stated_root;
        medium_errors =
          cymenixos.storage.boot_errors {
            pools.${pool_name} = pool;
            inherit bootloader file_systems;
          }
          ++ cymenixos.storage.renewal_errors {
            directory = "/usr/lib";
            inherit file_systems;
            persisted_directories =
              if persistence == null then [ ] else persistence.directories;
          };
      };
      disk = image_writer.disk {
        inherit stated_root disks;
        file = disk_file;
        medium = "fixed_disk";
      };
      writer = writer_program (
        image_writer.text {
          inherit dependencies bootloader;
          boot_root = "$root";
          boot_location = table.identity;
          format_text = format_text { inherit stated_root dependencies; };
        }
      );
    in
    {
      inherit errors;
      interface = {
        inherit writer;
        disks = [ disk ];
        early_archive =
          if bootloader.early_archive == null then null else early_archive_file;
      };
    };
in
adapter {
  port = ports.system.storage.disks;
  name = "image";
  dependencies.realizations.bootloader = realizations "bootloader" bootloader_channel;
  kernel_interfaces = [ "linux" ];
  implementation = image;
}
