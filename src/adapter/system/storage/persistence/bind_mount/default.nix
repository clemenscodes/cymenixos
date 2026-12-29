{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) account_homes field_values;
  inherit (builtins)
    attrNames
    catAttrs
    concatMap
    concatStringsSep
    elem
    filter
    head
    isString
    length
    sort
    split
    ;
  inherit (cymenixos)
    account_home
    adapter
    error
    packages
    ports
    process
    storage
    type
    ;
  inherit (packages)
    coreutils
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    concatStrings
    escapeShellArg
    hasPrefix
    optional
    splitString
    unique
    ;
  inherit (process) invocation;
  inherit (storage) ancestor_directories;
  directory_probe = writeShellApplication {
    name = "persistence-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      while [ "$#" -ge 2 ]; do
        persisted_path="$1"
        location="$2"
        shift 2
        if [ ! -d "$persisted_path" ]; then
          echo "probe: the persisted directory $persisted_path is missing"
          exit 1
        fi
        if [ ! -d "$location" ]; then
          echo "probe: the location $location of $persisted_path is missing"
          exit 1
        fi
      done
    '';
  };
  install = "${coreutils}/bin/install";
  mkdir = "${coreutils}/bin/mkdir";
  chown = "${coreutils}/bin/chown";
  chmod = "${coreutils}/bin/chmod";
  touch = "${coreutils}/bin/touch";
  mount = "${util-linux}/bin/mount";
  home_mode = "0700";
  persisted_path = persisted: persisted.path;
  persisted_ancestors = persisted: ancestor_directories persisted.path;
  absent_subvolume = {
    mount_point = null;
  };
  location_error = error.mismatch.type {
    path = [ "location" ];
    expectation = "a mounted file system or a mounted subvolume of it";
    finding = "a location that reaches none";
  };
  conflict_error =
    path:
    error.mismatch.type {
      path = [ "directories" ];
      expectation = "one declaration per persisted path";
      finding = "declarations of ${path} that differ";
    };
  entry_paths = entries: unique (catAttrs "path" entries);
  conflict_paths =
    entries:
    let
      conflict_presence =
        path: length (filter (entry: entry.path == path) entries) > 1;
    in
    filter conflict_presence (entry_paths entries);
  path_component = component: isString component && component != "";
  path_components = path: filter path_component (split "/" path);
  home_escape =
    relative: hasPrefix "/" relative || elem ".." (path_components relative);
  escape_error =
    name: kind: relative:
    error.mismatch.type {
      path = [
        "preferences"
        name
        "persistence"
        kind
      ];
      expectation = "a path below the home, without .. and without a leading /";
      finding = relative;
    };
  escape_errors =
    name: kind: relatives:
    map (escape_error name kind) (filter home_escape relatives);
  persisted_account =
    preferences: machine_directories: name:
    let
      owner_presence = directory: directory.owner == name;
      homes = preferences.${name} or [ ];
      home = account_home name;
      home_path = relative: "${home}/${relative}";
      persisted_paths = field: field_values [ "persistence" field ] homes;
      stated_directory_paths = unique (persisted_paths "directories");
      stated_file_paths = unique (persisted_paths "files");
      home_path_presence = relative: !(home_escape relative);
      directory_paths = filter home_path_presence stated_directory_paths;
      file_paths = filter home_path_presence stated_file_paths;
      directory = relative: {
        path = home_path relative;
        mode = home_mode;
      };
      file = relative: {
        path = home_path relative;
        directory.mode = home_mode;
      };
    in
    {
      inherit name home;
      owned_directories = filter owner_presence machine_directories;
      directories = map directory directory_paths;
      files = map file file_paths;
      errors =
        escape_errors name "directories" stated_directory_paths
        ++ escape_errors name "files" stated_file_paths;
    };
  persistence_presence =
    account:
    account.directories ++ account.files ++ account.owned_directories != [ ];
  directory_owner = directory: directory.owner;
  owner_presence = owner: owner != null;
  stated_accounts =
    preferences: machine_directories:
    let
      preference_names = attrNames preferences;
      owners = filter owner_presence (map directory_owner machine_directories);
      names = unique (preference_names ++ owners);
    in
    map (persisted_account preferences machine_directories) names;
  status = storage.installation_status;
  directory_probe_text = directory: ''
    if [ ! -d "$root"${escapeShellArg directory.path} ]; then
      probe_status=${toString status.vacancy}
    fi
  '';
  directory_creation_text = directory: ''
    install --directory --mode=${directory.mode} "$root"${escapeShellArg directory.path}
  '';
  binding_text = binding: ''
    install --directory --mode=${binding.mode} "$root"${escapeShellArg binding.location}
    mount --bind --mkdir "$root"${escapeShellArg binding.location} \
      "$root"${escapeShellArg binding.path}
  '';
  file_binding_text =
    binding:
    let
      location = escapeShellArg binding.location;
      path = escapeShellArg binding.path;
    in
    ''
      install --directory --mode=${binding.mode} "$(dirname "$root"${location})"
      install --directory "$(dirname "$root"${path})"
      touch "$root"${location} "$root"${path}
      mount --bind "$root"${location} "$root"${path}
    '';
  installation_programs =
    directories: bindings: file_bindings:
    let
      probe = writeShellApplication {
        name = "persistence-probe";
        runtimeInputs = [ coreutils ];
        text = ''
          root="$1"
          probe_status=${toString status.conformity}
          ${concatMapStrings directory_probe_text directories}exit "$probe_status"
        '';
      };
      creation = writeShellApplication {
        name = "persistence-creation";
        runtimeInputs = [ coreutils ];
        text = ''
          root="$1"
          ${concatMapStrings directory_creation_text directories}'';
      };
      binding = writeShellApplication {
        name = "persistence-mount";
        runtimeInputs = [
          coreutils
          util-linux
        ];
        text = concatStrings [
          "root=\"$1\"\n"
          (concatMapStrings binding_text bindings)
          (concatMapStrings file_binding_text file_bindings)
        ];
      };
    in
    {
      probe = "${probe}/bin/persistence-probe";
      creation = "${creation}/bin/persistence-creation";
      mount = "${binding}/bin/persistence-mount";
    };
  account_errors = account: account.errors;
  account_directories = account: account.directories;
  account_files = account: account.files;
in
adapter {
  port = ports.system.storage.persistence;
  name = "bind_mount";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations = {
    persistence = type.realizations "persistence" channels.persistence;
    home = type.realizations "home" channels.home;
  };
  realizations = [
    "early"
    "root"
    "probes"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      inherit (node) location;
      receptions = cymenixos.linux.offer_values dependencies.realizations.persistence;
      received_directories = field_values [ "directories" ] receptions;
      received_files = field_values [ "files" ] receptions;
      inherit (location) subvolume;
      inherit (dependencies)
        partition_file_systems
        volume_file_systems
        ;
      preferences = account_homes dependencies.realizations.home;
      account_records = stated_accounts preferences node.directories;
      accounts = filter persistence_presence account_records;
      home_errors = concatMap account_errors account_records;
      directories = unique (
        node.directories
        ++ received_directories
        ++ concatMap account_directories accounts
      );
      files = unique (
        node.files ++ received_files ++ concatMap account_files accounts
      );
      conflict_errors = map conflict_error (conflict_paths (directories ++ files));
      partition_name = "${location.pool}.${location.partition}";
      volume_locations = storage.volume_locations {
        locations = attrNames volume_file_systems;
        location = partition_name;
        name = location.volume;
      };
      volume_location_text = concatStringsSep ", " volume_locations;
      volume_collision_error = error.mismatch.type {
        path = [
          "location"
          "volume"
        ];
        expectation = "a volume that one location of the partition names";
        finding = "the volume ${location.volume} at ${volume_location_text}";
      };
      volume_collision_errors = optional (
        location.volume != null && length volume_locations > 1
      ) volume_collision_error;
      volume_file_system =
        if length volume_locations == 1 then
          volume_file_systems.${head volume_locations}
        else
          null;
      file_system =
        if location.volume == null then
          partition_file_systems.${partition_name} or null
        else
          volume_file_system;
      subvolume_mount = file_system.subvolumes.${subvolume} or absent_subvolume;
      mount_point =
        if file_system == null then
          null
        else if subvolume == null then
          file_system.mount_point
        else
          subvolume_mount.mount_point;
      mount_stage = file_system.mount_stage or "start";
      start_mount_presence =
        mount_point != null && mount_point != "/" && mount_stage != "initramfs";
      mount_stage_error = error.mismatch.type {
        path = [ "location" ];
        expectation =
          "a file system the initramfs mounts, since the initramfs binds every persisted path"
          + " before the activation";
        finding = "the file system at ${mount_point}, which the activation mounts";
      };
      errors =
        optional (mount_point == null && volume_collision_errors == [ ]) location_error
        ++ optional start_mount_presence mount_stage_error
        ++ volume_collision_errors
        ++ home_errors
        ++ conflict_errors;
      location_prefix = if mount_point == "/" then "" else mount_point;
      running_location_path = path: "${location_prefix}${path}";
      location_path = path: "/sysroot${running_location_path path}";
      root = path: "/sysroot${path}";
      home_invocation =
        account:
        invocation install [
          "--directory"
          "--mode=${home_mode}"
          (location_path account.home)
        ];
      directory_creation_invocation =
        directory:
        invocation install [
          "--directory"
          "--mode=${directory.mode}"
          (location_path directory.path)
        ];
      file_directory_invocation =
        file:
        invocation install [
          "--directory"
          "--mode=${file.directory.mode}"
          (dirOf (location_path file.path))
        ];
      directory_ancestors = concatMap persisted_ancestors directories;
      file_ancestors = concatMap persisted_ancestors files;
      ancestor_paths = unique (directory_ancestors ++ file_ancestors);
      ancestor_invocations =
        path:
        let
          reference = "--reference=${location_path path}";
        in
        [
          (invocation mkdir [
            "--parents"
            (root path)
          ])
          (invocation chown [
            reference
            (root path)
          ])
          (invocation chmod [
            reference
            (root path)
          ])
        ];
      path_depth = persisted: length (splitString "/" persisted.path);
      depth_order = first: second: path_depth first < path_depth second;
      directory_binding =
        directory:
        invocation mount [
          "--bind"
          "--mkdir"
          (location_path directory.path)
          (root directory.path)
        ];
      file_invocations =
        file:
        let
          inherit (file) path;
        in
        [
          (invocation touch [
            (location_path path)
            (root path)
          ])
          (invocation mount [
            "--bind"
            (location_path path)
            (root path)
          ])
        ];
      persistence_invocations =
        map home_invocation accounts
        ++ map directory_creation_invocation directories
        ++ map file_directory_invocation files
        ++ concatMap ancestor_invocations ancestor_paths
        ++ map directory_binding (sort depth_order directories)
        ++ concatMap file_invocations files;
      owned_paths =
        account:
        let
          persisted = map persisted_path (
            account.directories ++ account.files ++ account.owned_directories
          );
          home_presence = path: hasPrefix "${account.home}/" path;
          ancestors = concatMap ancestor_directories persisted;
          home_ancestors = filter home_presence ancestors;
          root_paths = unique ([ account.home ] ++ home_ancestors ++ persisted);
          location_paths = map running_location_path root_paths;
        in
        unique (root_paths ++ location_paths);
      ownership_invocation =
        account:
        invocation chown (
          [
            "--no-dereference"
            "${account.name}:"
          ]
          ++ owned_paths account
        );
      installed_directory = directory: {
        path = running_location_path directory.path;
        inherit (directory) mode;
      };
      installed_file_directory = file: {
        path = dirOf (running_location_path file.path);
        inherit (file.directory) mode;
      };
      installed_directories =
        map installed_directory (unique (node.directories ++ received_directories))
        ++ map installed_file_directory (unique (node.files ++ received_files));
      installed_binding = directory: {
        inherit (directory) mode;
        path = persisted_path directory;
        location = running_location_path (persisted_path directory);
      };
      installed_bindings = sort depth_order (map installed_binding directories);
      installed_file_binding = file: {
        inherit (file.directory) mode;
        path = persisted_path file;
        location = running_location_path (persisted_path file);
      };
      installed_file_bindings = map installed_file_binding files;
      outcome.interface = {
        directories = map persisted_path directories;
        installation =
          installation_programs installed_directories installed_bindings
            installed_file_bindings;
        realization = {
          probes = optional (directories != [ ]) {
            probes = [
              {
                name = "persistence";
                invocation = process.invocation "${directory_probe}/bin/persistence-probe" (
                  concatMap (binding: [
                    binding.path
                    binding.location
                  ]) installed_bindings
                );
                expectation = "every persisted directory and its location present";
              }
            ];
          };
          early = [
            {
              phases.persistence = persistence_invocations;
              required_paths = optional (mount_point != null) mount_point;
            }
          ];
          root = optional (accounts != [ ]) {
            phases.start = map ownership_invocation accounts;
          };
        };
      };
    in
    if errors == [ ] then outcome else { inherit errors; };
}
