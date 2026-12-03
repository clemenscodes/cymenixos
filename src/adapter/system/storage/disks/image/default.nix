{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    head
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
  inherit (packages) callPackage lib;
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
  partition_types = {
    data = "0FC63DAF-8483-4772-8E79-3D69D8477DE4";
    boot_code = "21686148-6449-6E6F-744E-656564454649";
  };
  boot_code_presence = partition: partition.purpose == "boot_code";
  boot_code_partitions = pool: filter boot_code_presence pool.partitions;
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
  boot_code_absence =
    stated_root:
    error.absence.boot_code {
      path = [ ];
      inherit (stated_root) pool_name;
    };
  partition_line =
    partition:
    let
      fields = [
        "uuid=${partition.identifier}"
        "name=${partition.name}"
        "type=${partition_types.${partition.purpose}}"
      ]
      ++ optional (partition.size != null) "size=${partition.size}";
    in
    "${concatStringsSep ", " fields}\n";
  partition_table_text =
    pool: "label: gpt\n" + concatMapStrings partition_line pool.partitions;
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
  format_text =
    {
      stated_root,
      bootloader,
    }:
    let
      inherit (stated_root) pool encryption subpool;
      encryption_writer = if encryption == null then null else encryption.writer;
      overhead = if encryption_writer == null then 0 else encryption_writer.overhead;
      root_position = toString stated_root.partition.position;
      partition_selection = "--noheadings --nr ${root_position} ${disk_file}";
      installation = bootloader.installation.disk;
      core_partition = head (boot_code_partitions pool);
      core_position = toString core_partition.position;
      core_selection = "--noheadings --nr ${core_position} ${disk_file}";
      installation_commands = optionalString (installation != null) ''
        core_start=$(partx --show --output START ${core_selection})
        core_sectors=$(partx --show --output SECTORS ${core_selection})
        ${installation} ${disk_file} "$core_start" "$core_sectors"
      '';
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
      sfdisk --quiet ${disk_file} <<'TABLE'
      ${partition_table_text pool}TABLE
      root_start=$(partx --show --output START ${partition_selection})
      root_sectors=$(partx --show --output SECTORS ${partition_selection})
      partition_bytes=$((root_sectors * 512))
      content_bytes=$((partition_bytes - ${toString overhead}))
      ${optionalString (encryption_writer != null) (key_text encryption_writer)}${
        optionalString (bootloader.early_archive != null) (
          early_archive_text bootloader.early_archive
        )
      }${preparation_text}${content_commands}${
        optionalString (encryption_writer != null) (encryption_text encryption_writer)
      }dd if=content.raw of=${disk_file} bs=512 seek="$root_start" conv=notrunc \
        status=none
      ${installation_commands}rm content.raw
      chmod --recursive u+w "$root"
      rm --recursive "$root"
    '';
  writer_program = text: callPackage ./writer { inherit text; };
  image =
    { dependencies, ... }:
    let
      inherit (dependencies) bootloader disks;
      stated_root = image_writer.root dependencies;
      inherit (stated_root) pool file_system;
      installation_absence =
        bootloader.installation.disk != null && boot_code_partitions pool == [ ];
      format_errors = optional (file_system.writer == null) (
        format_error file_system
      );
      errors = image_writer.errors {
        inherit stated_root format_errors;
        container_errors = container_errors stated_root;
        medium_errors = optional installation_absence (boot_code_absence stated_root);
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
          format_text = format_text { inherit stated_root bootloader; };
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
