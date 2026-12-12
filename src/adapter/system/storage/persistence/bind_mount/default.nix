{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    catAttrs
    concatMap
    concatStringsSep
    elem
    elemAt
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
    contribution
    error
    packages
    ports
    process
    storage
    ;
  inherit (packages)
    coreutils
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    hasPrefix
    optional
    splitString
    unique
    ;
  inherit (contribution) values;
  inherit (process) program_step;
  inherit (storage) ancestor_directories;
  install = "${coreutils}/bin/install";
  mkdir = "${coreutils}/bin/mkdir";
  chown = "${coreutils}/bin/chown";
  chmod = "${coreutils}/bin/chmod";
  touch = "${coreutils}/bin/touch";
  mount = "${util-linux}/bin/mount";
  home_mode = "0700";
  persisted_path = persisted: persisted.path;
  bind_step_name = path: "persistence ${path}";
  ancestor_step_name = path: "persistence ancestor ${path} mode";
  ancestor_names = path: map ancestor_step_name (ancestor_directories path);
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
  account_name = key: elemAt (splitString "." key) 1;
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
      account_key = key: account_name key == name;
      keys = filter account_key (attrNames preferences);
      key_homes = key: preferences.${key};
      homes = concatMap key_homes keys;
      home = account_home name;
      home_path = relative: "${home}/${relative}";
      persisted_paths = field: values [ "persistence" field ] homes;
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
      preference_names = map account_name (attrNames preferences);
      owners = filter owner_presence (map directory_owner machine_directories);
      names = unique (preference_names ++ owners);
    in
    map (persisted_account preferences machine_directories) names;
  status = storage.installation_status;
  directory_probe_text = directory: ''
    if [ ! -d "$root"${escapeShellArg directory.path} ]; then
      probe_status=${toString status.absence}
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
  installation_programs =
    directories: bindings:
    let
      probe = writeShellApplication {
        name = "persistence-probe";
        runtimeInputs = [ coreutils ];
        text = ''
          root="$1"
          probe_status=${toString status.presence}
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
        text = ''
          root="$1"
          ${concatMapStrings binding_text bindings}'';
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
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  implementation =
    {
      node,
      dependencies,
      contributions ? [ ],
      ...
    }:
    let
      inherit (node) location;
      received_directories = values [ "directories" ] contributions;
      received_files = values [ "files" ] contributions;
      inherit (location) subvolume;
      inherit (dependencies)
        partition_file_systems
        volume_file_systems
        preferences
        ;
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
      volume_places = storage.volume_places {
        places = attrNames volume_file_systems;
        place = partition_name;
        name = location.volume;
      };
      volume_place_text = concatStringsSep ", " volume_places;
      volume_collision_error = error.mismatch.type {
        path = [
          "location"
          "volume"
        ];
        expectation = "a volume that one place of the partition names";
        finding = "the volume ${location.volume} at ${volume_place_text}";
      };
      volume_collision_errors = optional (
        location.volume != null && length volume_places > 1
      ) volume_collision_error;
      volume_file_system =
        if length volume_places == 1 then
          volume_file_systems.${head volume_places}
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
      mount_plan = file_system.mount_plan or "start";
      start_mount_presence =
        mount_point != null && mount_point != "/" && mount_plan != "initramfs";
      mount_plan_error = error.mismatch.type {
        path = [ "location" ];
        expectation =
          "a file system the initramfs mounts, since the initramfs binds every persisted path"
          + " before the activation";
        finding = "the file system at ${mount_point}, which a step of the start mounts";
      };
      errors =
        optional (mount_point == null && volume_collision_errors == [ ]) location_error
        ++ optional start_mount_presence mount_plan_error
        ++ volume_collision_errors
        ++ home_errors
        ++ conflict_errors;
      storage_step_name = storage.mount_step_name mount_point;
      location_prefix = if mount_point == "/" then "" else mount_point;
      running_location_path = path: "${location_prefix}${path}";
      location_path = path: "/mnt-root${running_location_path path}";
      root = path: "/mnt-root${path}";
      home_step =
        account:
        program_step "persistence home ${account.name}" install
          [
            "--directory"
            "--mode=${home_mode}"
            (location_path account.home)
          ]
          [ storage_step_name ];
      home_steps = map home_step accounts;
      creation_predecessors = [ storage_step_name ] ++ catAttrs "name" home_steps;
      directory_creation_step =
        directory:
        program_step "persistence ${directory.path} directory" install [
          "--directory"
          "--mode=${directory.mode}"
          (location_path directory.path)
        ] creation_predecessors;
      file_directory_step =
        file:
        program_step "persistence ${file.path} directories" install [
          "--directory"
          "--mode=${file.directory.mode}"
          (dirOf (location_path file.path))
        ] creation_predecessors;
      directory_creation_steps = map directory_creation_step directories;
      file_directory_steps = map file_directory_step files;
      creation_steps = directory_creation_steps ++ file_directory_steps;
      creation_names = catAttrs "name" creation_steps;
      directory_paths = map persisted_path directories;
      enclosing_names =
        path:
        let
          ancestors = ancestor_directories path;
          enclosing = directory_path: elem directory_path ancestors;
          enclosing_paths = filter enclosing directory_paths;
        in
        map bind_step_name enclosing_paths;
      directory_ancestors = concatMap persisted_ancestors directories;
      file_ancestors = concatMap persisted_ancestors files;
      ancestor_paths = unique (directory_ancestors ++ file_ancestors);
      ancestor_steps =
        path:
        let
          reference = "--reference=${location_path path}";
          creation =
            program_step "persistence ancestor ${path}" mkdir
              [
                "--parents"
                (root path)
              ]
              [ "root" ];
          ownership = program_step "persistence ancestor ${path} owner" chown [
            reference
            (root path)
          ] ([ creation.name ] ++ creation_names);
          permission =
            program_step (ancestor_step_name path) chmod
              [
                reference
                (root path)
              ]
              [ ownership.name ];
        in
        [
          creation
          ownership
          permission
        ];
      directory_steps =
        directory:
        let
          inherit (directory) path;
          predecessors = [
            "root"
            (directory_creation_step directory).name
          ]
          ++ ancestor_names path
          ++ enclosing_names path;
          bind_step = program_step (bind_step_name path) mount [
            "--bind"
            "--mkdir"
            (location_path path)
            (root path)
          ] predecessors;
        in
        [ bind_step ];
      file_steps =
        file:
        let
          inherit (file) path;
          predecessors = [
            (file_directory_step file).name
          ]
          ++ ancestor_names path
          ++ enclosing_names path;
          creation_step = program_step "persistence ${path} files" touch [
            (location_path path)
            (root path)
          ] predecessors;
          bind_step =
            program_step (bind_step_name path) mount
              [
                "--bind"
                (location_path path)
                (root path)
              ]
              [ creation_step.name ];
        in
        [
          creation_step
          bind_step
        ];
      steps =
        home_steps
        ++ creation_steps
        ++ concatMap ancestor_steps ancestor_paths
        ++ concatMap directory_steps directories
        ++ concatMap file_steps files;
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
      ownership_step =
        account:
        program_step "persistence owner ${account.name}" chown (
          [
            "--no-dereference"
            "${account.name}:"
          ]
          ++ owned_paths account
        ) [ "activation" ];
      ownership_steps = map ownership_step accounts;
      initramfs_contribution = contribution ports.flavors.startup.initramfs {
        steps.root = steps;
      };
      hierarchy_contribution = contribution ports.flavors.base.hierarchy {
        steps.start = ownership_steps;
      };
      persistence_contributions = [
        initramfs_contribution
      ]
      ++ optional (accounts != [ ]) hierarchy_contribution;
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
      binding_depth = binding: length (splitString "/" binding.path);
      installed_bindings = sort (
        first: second: binding_depth first < binding_depth second
      ) (map installed_binding directories);
      outcome = {
        interface.installation = installation_programs installed_directories installed_bindings;
        contributions = persistence_contributions;
      };
    in
    if errors == [ ] then outcome else { inherit errors; };
}
