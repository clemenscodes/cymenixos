{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    filter
    hasAttr
    head
    sort
    stringLength
    toString
    ;
  inherit (cymenixos)
    adapter
    error
    linux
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
  image_writer = linux.image_writer { inherit cymenixos; };
  type_mismatch = error.mismatch.type;
  disk_file = "disk.raw";
  early_archive_file = "early_files.cpio";
  adapter_path = [ "adapter" ];
  kind_records = pool: kind: filter (record: record.kind == kind) pool.partitions;
  partition_selection =
    record: "--noheadings --nr ${toString record.number} ${disk_file}";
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
    dd if=extra.raw of=${disk_file} bs=512 seek="$extra_start" conv=notrunc \
      status=none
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
      firmware_extra = name: {
        record = head (filter (record: record.name == name) pool.partitions);
        inherit (pool.file_systems.${name}) mount_point writer;
      };
      owner_place = record: "${pool_name}.${record.name}";
      encrypted_presence =
        record: unlocking != null && hasAttr record.identifier unlocking.devices;
      owner_presence =
        record:
        let
          file_system = partition_file_systems.${owner_place record} or null;
        in
        record.ownership == "system"
        && record.name != stated_root.partition_name
        && !(hasAttr (owner_place record) subpools)
        && !(encrypted_presence record)
        && file_system != null
        && file_system.mount_point != null
        && file_system.writer != null;
      owner_extra = record: {
        inherit record;
        inherit (partition_file_systems.${owner_place record}) mount_point writer;
      };
      firmware_extras = map firmware_extra (attrNames pool.file_systems);
      owner_extras = map owner_extra (filter owner_presence pool.partitions);
    in
    sort mount_depth_order (firmware_extras ++ owner_extras);
  boot_code_text =
    { pool, installation }:
    let
      bios_records = kind_records pool "bios_boot";
      record = head bios_records;
      partition_commands = ''
        core_start=$(partx --show --output START ${partition_selection record})
        core_sectors=$(partx --show --output SECTORS ${partition_selection record})
        ${installation} ${disk_file} "$core_start" "$core_sectors" ${toString record.number}
      '';
      gap_commands = ''
        first_start=$(partx --show --output START --noheadings --nr 1 ${disk_file})
        ${installation} ${disk_file} 1 "$((first_start - 1))" ""
      '';
    in
    if installation == null then
      ""
    else if bios_records != [ ] then
      partition_commands
    else if pool.table == "mbr" then
      gap_commands
    else
      "";
  format_text =
    {
      stated_root,
      dependencies,
    }:
    let
      inherit (dependencies) bootloader;
      inherit (stated_root) pool encryption subpool;
      inherit (bootloader) installation files;
      role = head pool.disks;
      encryption_writer = if encryption == null then null else encryption.writer;
      overhead = if encryption_writer == null then 0 else encryption_writer.overhead;
      root_selection = partition_selection stated_root.partition;
      system_records = kind_records pool "efi_system";
      system_mount = record: pool.file_systems.${record.name}.mount_point;
      system_tree_text =
        record: tree_text installation.efi_system (system_mount record);
      system_tree_texts = optionalString (installation.efi_system != null) (
        concatMapStrings system_tree_text (
          filter (record: hasAttr record.name pool.file_systems) system_records
        )
      );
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
      truncate --size "$size" ${disk_file}
      cymenixos table ${writeText "table.json" pool.tables.${role}} ${disk_file}
      root_start=$(partx --show --output START ${root_selection})
      root_sectors=$(partx --show --output SECTORS ${root_selection})
      partition_bytes=$((root_sectors * 512))
      content_bytes=$((partition_bytes - ${toString overhead}))
      ${optionalString (encryption_writer != null) (key_text encryption_writer)}${
        optionalString (bootloader.early_archive != null) (
          early_archive_text bootloader.early_archive
        )
      }${preparation_text}${system_tree_texts}${boot_tree_text}${extra_texts}${content_commands}${
        optionalString (encryption_writer != null) (encryption_text encryption_writer)
      }dd if=content.raw of=${disk_file} bs=512 seek="$root_start" conv=notrunc \
        status=none
      ${
        boot_code_text {
          inherit pool;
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
      inherit (cymenixos) transition_program;
    };
  image =
    { dependencies, ... }:
    let
      inherit (dependencies)
        bootloader
        disks
        partition_file_systems
        volume_file_systems
        ;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool pool_name file_system;
      format_errors = optional (file_system.writer == null) (
        format_error file_system
      );
      file_systems =
        attrValues partition_file_systems
        ++ attrValues volume_file_systems
        ++ attrValues pool.file_systems;
      errors = image_writer.errors {
        inherit stated_root format_errors;
        container_errors = container_errors stated_root;
        medium_errors = cymenixos.storage.boot_errors {
          inherit
            pool
            pool_name
            bootloader
            file_systems
            ;
        };
      };
      disk = image_writer.disk {
        inherit stated_root disks;
        file = disk_file;
        medium = "fixed_disk";
      };
      writer = writer_program (
        image_writer.text {
          inherit dependencies;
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
  implementation = image;
}
