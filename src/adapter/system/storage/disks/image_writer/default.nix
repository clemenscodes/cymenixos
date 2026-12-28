{ cymenixos, ... }:
let
  inherit (cymenixos.linux) boot_menu;
  inherit (builtins)
    concatStringsSep
    elem
    filter
    hasAttr
    head
    ;
  inherit (cymenixos.packages) lib writeShellScript;
  inherit (lib) boolToString concatMapStrings optional;
  inherit (cymenixos) error;
  record_name = record: record.name;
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
  menu_expressions = concatStringsSep " " [
    ''--expression "s|@generation_name@|$generation_name|g"''
    ''--expression "s|@generation@|$generation_location|g"''
  ];
  root =
    dependencies:
    let
      inherit (dependencies)
        storage
        pools
        subpools
        unlocking
        ;
      storage_root = storage.root;
      pool = pools.${storage_root.pool} or null;
      partition_names = map record_name pool.partitions;
      partition_presence =
        pool != null && elem storage_root.partition partition_names;
      root_member = record: record.name == storage_root.partition;
      partition = head (filter root_member pool.partitions);
      partition_location = "${storage_root.pool}.${storage_root.partition}";
      encryption_presence =
        unlocking != null && hasAttr partition_location unlocking.devices;
      volume_presence = storage_root.volume != null;
      file_systems =
        if volume_presence then
          dependencies.volume_file_systems
        else
          dependencies.partition_file_systems;
      root_location = concatStringsSep "." (
        [
          storage_root.pool
          storage_root.partition
        ]
        ++ optional volume_presence storage_root.volume
      );
    in
    {
      inherit (storage_root) volume;
      pool_name = storage_root.pool;
      partition_name = storage_root.partition;
      inherit pool partition_presence;
      inherit partition;
      file_system = file_systems.${root_location} or null;
      subpool =
        if volume_presence then subpools.${partition_location} or null else null;
      encryption =
        if encryption_presence then { inherit (unlocking) writer; } else null;
    };
  volume_error =
    stated_root:
    error.mismatch.type {
      path = [ "adapter" ];
      expectation = "a root file system on a partition";
      finding = "the volume ${stated_root.volume} of a subpool";
    };
  errors =
    {
      stated_root,
      container_errors,
      format_errors,
      medium_errors,
    }:
    let
      inherit (stated_root)
        pool
        pool_name
        partition_name
        partition_presence
        file_system
        ;
      file_system_absence = error.absence.file_system {
        path = [ ];
        inherit partition_name;
      };
      disk_absence = error.absence.disk {
        path = [ ];
        inherit pool_name;
      };
    in
    if !partition_presence then
      [ ]
    else if container_errors != [ ] then
      container_errors
    else if file_system == null then
      [ file_system_absence ]
    else if format_errors != [ ] then
      format_errors
    else
      optional (pool.disks == [ ]) disk_absence ++ medium_errors;
  disk =
    {
      stated_root,
      disks,
      file,
      medium,
    }:
    let
      role = head stated_root.pool.disks;
    in
    {
      inherit role file medium;
      inherit (disks.entries.${role}) serial;
    };
  text =
    {
      dependencies,
      bootloader,
      boot_root,
      boot_location,
      format_text,
      store_copy ? true,
    }:
    let
      creation_program = writeShellScript "hierarchy-creation" ''
        root="$1"
        generation="$2"
        if [ ! -e "$root$generation" ]; then
          mount --rbind /nix/store "$root/nix/store"
        fi
        mount --rbind /dev "$root/dev"
        mount --rbind /proc "$root/proc"
        command="$generation/cymenixos/bin/cymenixos"
        chroot "$root" "$command" hierarchy --contents "$generation" >&2
        exec chroot "$root" "$command" hierarchy --location "$generation"
      '';
      inherit (dependencies)
        kernels
        initramfs
        flavors
        ;
      menu = boot_menu.menu {
        inherit bootloader kernels;
        inherit (flavors.settings) default_flavor;
      };
      boot_directory = boot_location bootloader.files.directory;
      boot_file_copy =
        flavor:
        let
          directory = "${boot_root}${boot_directory}/$generation_name/${flavor}";
        in
        ''
          mkdir --parents "${directory}"
          cp ${kernels.${flavor}.image} "${directory}/kernel"
          cp ${initramfs.${flavor}.image} "${directory}/initramfs"
        '';
      boot_file_copies = concatMapStrings boot_file_copy menu.flavor_order;
      menu_path = boot_location bootloader.menu.path;
      menu_directory = ''"${boot_root}$(dirname ${menu_path})"'';
    in
    ''
      generation="$1"
      store_paths="''${3-}"
      store_copy=${boolToString store_copy}
      generation_name=$(basename "$generation")
      root="$PWD/root"
      profile="$root/nix/var/nix/profiles/cymenixos"
      mkdir --parents ${mount_points} ${menu_directory} "$profile"
      if [ -n "$store_paths" ]; then
        if [ "$store_copy" = true ] && [ "''${STORE_SUPPLY-closure}" != image ]; then
          echo "disk-writer: copying closure"
          while read -r store_path; do
            cp --archive "$store_path" "$root/nix/store/"
          done < "$store_paths"
        fi
        registration="$(dirname "$store_paths")/registration"
        if [ -r "$registration" ]; then
          nix-store --store "$root" --option build-users-group "" \
            --load-db < "$registration"
        fi
        echo "disk-writer: closure registered (''${SECONDS}s)"
      fi
      mkdir --parents "$root/dev" "$root/proc" "$root/tmp"
      generation_location=$(unshare --user --map-root-user --mount \
        ${creation_program} "$root" "$generation")
      echo "disk-writer: packages written below /usr/lib (''${SECONDS}s)"
      if [ "$store_copy" = false ]; then
        rm --recursive --force "$root/nix/var/nix/db"
      fi
      ${boot_file_copies}sed ${menu_expressions} \
        > "${boot_root}${menu_path}" <<'MENU'
      ${menu.text}
      MENU
      ln --symbolic "$generation" "$profile/machine-1-link"
      ln --symbolic machine-1-link "$profile/machine"
      ${format_text}'';
in
cymenixos.family {
  inherit
    root
    volume_error
    errors
    disk
    text
    ;
}
