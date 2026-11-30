{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    elem
    filter
    hasAttr
    head
    ;
  inherit (packages) callPackage lib;
  inherit (lib)
    concatMapStrings
    hasPrefix
    optional
    optionalString
    removePrefix
    removeSuffix
    replaceStrings
    ;
  inherit (core.module_system) adapter;
  type_mismatch = core.module_system.error.mismatch.type;
  disk_file = "disk.raw";
  adapter_path = [ "adapter" ];
  subvolume_root = subvolume: subvolume.mount_point == "/";
  root_subvolumes =
    file_system: filter subvolume_root (attrValues file_system.subvolumes);
  subvolume_placement =
    file_system: name:
    let
      inherit (file_system.subvolumes.${name}) mount_point;
      mount_directory = "$root${mount_point}";
      subvolume_directory = "$root/${name}";
    in
    if mount_directory == subvolume_directory then
      ''
        mkdir --parents "${subvolume_directory}"
      ''
    else
      ''
        mkdir --parents "${mount_directory}"
        mv "${mount_directory}" "${subvolume_directory}"
        mkdir "${mount_directory}"
      '';
  subvolume_argument = name: "--subvol rw:${name}";
  partition_types = {
    data = "0FC63DAF-8483-4772-8E79-3D69D8477DE4";
    boot_code = "21686148-6449-6E6F-744E-656564454649";
  };
  boot_code_presence = partition: partition.purpose == "boot_code";
  boot_code_partitions = pool: filter boot_code_presence pool.partitions;
  formatters = {
    ext4 = label: _: ''
      chown --recursive 0:0 "$root"
      mke2fs -q -t ext4 -d "$root" -L ${label} root.raw "$((root_sectors / 2))k"
    '';
    btrfs =
      label: file_system:
      let
        subvolume_names = attrNames file_system.subvolumes;
        placement = subvolume_placement file_system;
        placements = concatMapStrings placement subvolume_names;
        subvolume_arguments = concatStringsSep " " (
          map subvolume_argument subvolume_names
        );
        btrfs_options = ''--quiet --label ${label} --rootdir "$root"'';
      in
      ''
        chown --recursive 0:0 "$root"
        ${placements}truncate --size "$((root_sectors * 512))" root.raw
        mkfs.btrfs ${btrfs_options} ${subvolume_arguments} root.raw
      '';
  };
  format_names = concatStringsSep ", " (attrNames formatters);
  format_error =
    file_system:
    type_mismatch {
      path = adapter_path;
      expectation = "a root file system the image writes, ${format_names}";
      finding = file_system.format;
    };
  volume_error =
    root:
    type_mismatch {
      path = adapter_path;
      expectation = "a root file system on a partition";
      finding = "the volume ${root.volume} of a subpool";
    };
  subvolume_error = type_mismatch {
    path = adapter_path;
    expectation = "a root on the top level of its file system";
    finding = "a root on a subvolume";
  };
  file_system_error =
    root:
    type_mismatch {
      path = [ ];
      expectation = "a file system on the root that the storage states";
      finding = "the partition ${root.partition} without one";
    };
  disk_error =
    root:
    type_mismatch {
      path = [ ];
      expectation = "a disk of the pool ${root.pool} of the root";
      finding = "none";
    };
  installation_error =
    root:
    type_mismatch {
      path = [ ];
      expectation =
        "a partition of the purpose boot_code in the pool ${root.pool} "
        + "for the bootloader";
      finding = "none";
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
  root_directory = directory: ''"$root/${directory}"'';
  system_directories = [
    "nix/store"
    "proc"
    "sys"
    "dev"
    "run"
    "tmp"
    "etc"
    "var"
  ];
  mount_points = concatStringsSep " " (map root_directory system_directories);
  writer_text =
    {
      root,
      pool,
      root_file_system,
      bootloader,
      hierarchies,
      flavor_order,
    }:
    let
      root_member = partition: partition.name == root.partition;
      root_partition = head (filter root_member pool.partitions);
      root_position = toString root_partition.position;
      boot_mount_point = removeSuffix "/" bootloader.files.mount_point;
      menu_location =
        system_path:
        let
          location = removePrefix boot_mount_point system_path;
        in
        if hasPrefix "/" location then location else "/${location}";
      boot_directory = bootloader.files.directory;
      generation_directory = "${boot_directory}/@generation_name@";
      flavor_directory = flavor: "${generation_directory}/${flavor}";
      entry =
        flavor:
        let
          hierarchy = hierarchies.${flavor};
          activation = "init=@generation@/flavors/${flavor}/activation";
          parameters = hierarchy.parameters ++ [ activation ];
          placeholders = [
            "@title@"
            "@kernel@"
            "@initramfs@"
            "@parameters@"
          ];
          values = [
            "cymenixos 1 ${flavor}"
            (menu_location "${flavor_directory flavor}/kernel")
            (menu_location "${flavor_directory flavor}/initramfs")
            (concatStringsSep " " parameters)
          ];
        in
        replaceStrings placeholders values bootloader.menu.entry_template;
      menu_text = bootloader.menu.header + concatMapStrings entry flavor_order;
      boot_file_copy =
        flavor:
        let
          directory = "$root${boot_directory}/$generation_name/${flavor}";
          hierarchy = hierarchies.${flavor};
        in
        ''
          mkdir --parents "${directory}"
          cp ${hierarchy.kernel} "${directory}/kernel"
          cp ${hierarchy.initramfs} "${directory}/initramfs"
        '';
      boot_file_copies = concatMapStrings boot_file_copy flavor_order;
      menu_path = bootloader.menu.path;
      menu_directory = ''"$root$(dirname ${menu_path})"'';
      menu_expressions = concatStringsSep " " [
        ''--expression "s|@generation_name@|$generation_name|g"''
        ''--expression "s|@generation@|$generation|g"''
      ];
      partition_selection = "--noheadings --nr ${root_position} ${disk_file}";
      inherit (bootloader) installation;
      core_partition = head (boot_code_partitions pool);
      core_position = toString core_partition.position;
      core_selection = "--noheadings --nr ${core_position} ${disk_file}";
      installation_commands = optionalString (installation != null) ''
        core_start=$(partx --show --output START ${core_selection})
        core_sectors=$(partx --show --output SECTORS ${core_selection})
        ${installation} ${disk_file} "$core_start" "$core_sectors"
      '';
      root_label = root.partition;
      formatter = formatters.${root_file_system.format};
      file_system_creation = formatter root_label root_file_system;
    in
    ''
      generation="$1"
      size="$2"
      store_paths="''${3-}"
      generation_name=$(basename "$generation")
      root="$PWD/root"
      profile="$root/nix/var/nix/profiles/cymenixos"
      mkdir --parents ${mount_points} ${menu_directory} "$profile"
      if [ -n "$store_paths" ]; then
        while read -r store_path; do
          cp --archive "$store_path" "$root/nix/store/"
        done < "$store_paths"
      fi
      ${boot_file_copies}sed ${menu_expressions} > "$root${menu_path}" <<'MENU'
      ${menu_text}
      MENU
      ln --symbolic "$generation" "$profile/machine-1-link"
      ln --symbolic machine-1-link "$profile/machine"
      truncate --size "$size" ${disk_file}
      sfdisk --quiet ${disk_file} <<'TABLE'
      ${partition_table_text pool}TABLE
      root_start=$(partx --show --output START ${partition_selection})
      root_sectors=$(partx --show --output SECTORS ${partition_selection})
      fakeroot -- "$BASH" -e -s -- "$root" "$root_sectors" <<'FORMATTER'
      root="$1"
      root_sectors="$2"
      ${file_system_creation}FORMATTER
      dd if=root.raw of=${disk_file} bs=512 seek="$root_start" conv=notrunc \
        status=none
      ${installation_commands}rm root.raw
      chmod --recursive u+w "$root"
      rm --recursive "$root"
    '';
  writer_program =
    arguments: callPackage ./writer { text = writer_text arguments; };
  record_name = record: record.name;
  image =
    { dependencies, ... }:
    let
      inherit (dependencies)
        storage
        disks
        pools
        bootloader
        hierarchies
        flavors
        ;
      inherit (storage) root;
      pool = pools.${root.pool} or null;
      partition_names = map record_name pool.partitions;
      partition_presence = pool != null && elem root.partition partition_names;
      file_systems =
        if root.volume == null then
          dependencies.partition_file_systems
        else
          dependencies.volume_file_systems;
      root_place = concatStringsSep "." (
        [
          root.pool
          root.partition
        ]
        ++ optional (root.volume != null) root.volume
      );
      root_file_system = file_systems.${root_place} or null;
      inherit (flavors.settings) default_flavor;
      flavor_names = attrNames hierarchies;
      default_mismatch = flavor: flavor != default_flavor;
      remaining_flavors = filter default_mismatch flavor_names;
      default_presence = elem default_flavor flavor_names;
      default_flavors = optional default_presence default_flavor;
      flavor_order = default_flavors ++ remaining_flavors;
      installation_absence =
        bootloader.installation != null && boot_code_partitions pool == [ ];
      disk_role = head pool.disks;
      disk = {
        role = disk_role;
        inherit (disks.entries.${disk_role}) serial;
        file = disk_file;
      };
      errors =
        if !partition_presence then
          [ ]
        else if root.volume != null then
          [ (volume_error root) ]
        else if root_file_system == null then
          [ (file_system_error root) ]
        else if root_subvolumes root_file_system != [ ] then
          [ subvolume_error ]
        else if !(hasAttr root_file_system.format formatters) then
          [ (format_error root_file_system) ]
        else
          optional (pool.disks == [ ]) (disk_error root)
          ++ optional installation_absence (installation_error root);
      writer = writer_program {
        inherit
          root
          pool
          root_file_system
          bootloader
          hierarchies
          flavor_order
          ;
      };
    in
    {
      inherit errors;
      interface = {
        inherit writer;
        disks = [ disk ];
      };
    };
in
adapter {
  port = ports.system.storage.disks;
  name = "image";
  implementation = image;
}
