{
  packages,
  process,
  invocation_program,
}:
let
  inherit (builtins)
    any
    attrValues
    concatMap
    filter
    readFile
    ;
  inherit (packages)
    coreutils
    gnugrep
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    getExe
    hasPrefix
    optionalAttrs
    sort
    splitString
    unique
    ;
  system_directories = [
    "/bin"
    "/boot"
    "/dev"
    "/efi"
    "/etc"
    "/home"
    "/lib"
    "/lib64"
    "/nix"
    "/opt"
    "/proc"
    "/root"
    "/run"
    "/sbin"
    "/sys"
    "/tmp"
    "/usr"
    "/var"
  ];
  containment =
    path: directory: path == directory || hasPrefix "${directory}/" path;
  system_path = path: path == "/" || any (containment path) system_directories;
  required_path =
    required_paths: mount_point:
    system_path mount_point
    || any (path: containment path mount_point) required_paths;
  offer_pool = offer: offer.entry_names.pool or null;
  offer_mount_points = offer: offer.value.mount_points or [ ];
  offer_paths = offer: offer.value.required_paths or [ ];
  pool_mount_points =
    offers: pool:
    sort (first: second: first < second) (
      unique (
        concatMap offer_mount_points (filter (offer: offer_pool offer == pool) offers)
      )
    );
  dispensable_pools =
    offers:
    let
      required_paths = concatMap offer_paths offers;
      pools = unique (filter (pool: pool != null) (map offer_pool offers));
      dispensable =
        pool:
        let
          mount_points = pool_mount_points offers pool;
        in
        mount_points != [ ] && !(any (required_path required_paths) mount_points);
    in
    filter dispensable pools;
  source_prefix = "absent-";
  cover_program = writeShellApplication {
    name = "pool-cover";
    runtimeInputs = [
      coreutils
      util-linux
    ];
    runtimeEnv = {
      SOURCE_PREFIX = source_prefix;
      OMISSION_FILE = invocation_program.omission_file;
    };
    text = readFile ./pool_cover.sh;
  };
  pool_invocation =
    {
      pool,
      invocations,
      mount_points,
      root,
    }:
    let
      program = invocation_program.executable {
        name = "pool-${pool}";
        inherit invocations;
      };
    in
    process.invocation (getExe cover_program) (
      [
        pool
        program
        root
      ]
      ++ mount_points
    )
    // {
      necessity = "none";
    };
  mount_invocations =
    offers:
    let
      required_paths = concatMap offer_paths offers;
      stated_mount = offer: mount: mount // { pool = offer_pool offer; };
      offer_mounts = offer: map (stated_mount offer) (offer.value.mounts or [ ]);
      covered_mount =
        mount:
        mount
        // {
          invocations =
            if mount.pool == null || required_path required_paths mount.mount_point then
              mount.invocations
            else
              [
                (pool_invocation {
                  inherit (mount) pool invocations;
                  mount_points = [ mount.mount_point ];
                  root = "";
                })
              ];
        };
    in
    map covered_mount (concatMap offer_mounts offers);
  presence_program = writeShellApplication {
    name = "path-presence";
    runtimeInputs = [
      coreutils
      gnugrep
      util-linux
    ];
    runtimeEnv = {
      SOURCE_PREFIX = source_prefix;
      OMISSION_FILE = invocation_program.omission_file;
    };
    text = readFile ./path_presence.sh;
  };
  invocation_words =
    invocation:
    let
      argument_words = map (argument: argument.text or "") (
        invocation.arguments or [ ]
      );
      environment_words = attrValues (invocation.environment or { });
      word_parts =
        word:
        concatMap (splitString "=") (
          splitString ":" (if word == null then "" else word)
        );
    in
    concatMap word_parts (argument_words ++ environment_words);
  data_path = path: hasPrefix "/" path && !(system_path path);
  invocation_paths = invocation: filter data_path (invocation_words invocation);
  presence_invocations =
    {
      name,
      paths,
      invocation,
      service_control ? null,
    }:
    let
      data_paths = unique (paths ++ invocation_paths invocation);
    in
    if data_paths == [ ] then
      [ ]
    else
      [
        (
          process.invocation (getExe presence_program) ([ name ] ++ data_paths)
          // {
            environment = optionalAttrs (service_control != null) {
              SERVICE_CONTROL = service_control;
            };
          }
        )
      ];
in
{
  inherit
    dispensable_pools
    invocation_paths
    mount_invocations
    pool_mount_points
    pool_invocation
    presence_invocations
    source_prefix
    ;
}
