{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatMap
    filter
    foldl'
    stringLength
    substring
    ;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    ;
  inherit (packages)
    coreutils
    e2fsprogs
    gawk
    lib
    runtimeShellPackage
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    escapeShellArg
    optional
    optionalString
    ;
  status = cymenixos.storage.installation_status;
  location_file = "/var/lib/swap/resumption";
  early_location_file = "/swap/resumption";
  linux_creation = writeShellApplication {
    name = "swap-file-creation";
    runtimeInputs = [
      util-linux
      coreutils
    ];
    text = ''
      fallocate --length "$2" "$1"
      chmod 0600 "$1"
      mkswap "$1"
    '';
  };
  linux_offset = writeShellApplication {
    name = "swap-file-offset";
    runtimeInputs = [
      e2fsprogs
      gawk
    ];
    text = ''
      filefrag -v "$1" | awk '$1 == "0:" { sub(/[.][.]$/, "", $4); print $4 }'
    '';
  };
  linux_swap_file = {
    creation = "${linux_creation}/bin/swap-file-creation";
    offset = "${linux_offset}/bin/swap-file-offset";
  };
  mount_points =
    file_system:
    optional (file_system.mount_point != null) file_system.mount_point
    ++ map (subvolume: subvolume.mount_point) (attrValues file_system.subvolumes);
  containment =
    path: mount_point:
    let
      prefix = if mount_point == "/" then "/" else "${mount_point}/";
    in
    substring 0 (stringLength prefix) path == prefix;
  candidates =
    path: file_system:
    map (mount_point: {
      inherit mount_point file_system;
    }) (filter (containment path) (mount_points file_system));
  deeper_candidate =
    chosen_candidate: candidate:
    if
      chosen_candidate == null
      ||
        stringLength candidate.mount_point > stringLength chosen_candidate.mount_point
    then
      candidate
    else
      chosen_candidate;
  path_swap_file =
    { path, dependencies }:
    let
      file_systems =
        attrValues dependencies.partition_file_systems
        ++ attrValues dependencies.volume_file_systems;
      chosen_candidate = foldl' deeper_candidate null (
        concatMap (candidates path) file_systems
      );
      file_system_swap_file =
        if chosen_candidate == null then
          null
        else
          chosen_candidate.file_system.swap_file;
    in
    if file_system_swap_file == null then
      linux_swap_file
    else
      file_system_swap_file;
  location_program =
    swap_file:
    writeShellApplication {
      name = "swap-location";
      runtimeInputs = [
        util-linux
        coreutils
      ];
      text = ''
        swap_file="$1"
        location_file="$2"
        if [ ! -e "$swap_file" ]; then
          exit 0
        fi
        identifier="$(findmnt --noheadings --output UUID --target "$swap_file")"
        offset="$(${swap_file.offset} "$swap_file")"
        if [ -z "$identifier" ]; then
          echo "error: swap-location: no uuid for $swap_file" >&2
          exit 1
        fi
        if [ -z "$offset" ]; then
          echo "error: swap-location: no first extent in $swap_file" >&2
          exit 1
        fi
        install --directory --mode=0700 "$(dirname "$location_file")"
        printf '%s\n%s\n' "$identifier" "$offset" > "$location_file.draft"
        mv --force "$location_file.draft" "$location_file"
      '';
    };
  file_program =
    swap_file:
    writeShellApplication {
      name = "swap-file";
      runtimeInputs = [ coreutils ];
      text = ''
        swap_file="$1"
        size="$2"
        if [ ! -e "$swap_file" ]; then
          install --directory "$(dirname "$swap_file")"
          ${swap_file.creation} "$swap_file" "$size"
        fi
      '';
    };
  resumption_program = writeShellApplication {
    name = "swap-resumption";
    runtimeInputs = [
      coreutils
      util-linux
    ];
    text = ''
      location_file="$1"
      if [ -e "$location_file" ]; then
        {
          IFS= read -r identifier
          IFS= read -r offset
        } < "$location_file"
        if ! device="$(blkid --uuid "$identifier")"; then
          echo "error: swap-resumption: no device with uuid $identifier" >&2
          exit 1
        fi
        device_identity="$(stat --dereference --format '%t %T' "$device")"
        read -r major minor <<< "$device_identity"
        printf '%s' "$offset" > /sys/power/resume_offset
        printf '%d:%d' "0x$major" "0x$minor" > /sys/power/resume
      fi
    '';
  };
in
adapter {
  port = ports.system.storage.swap;
  name = "linux";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "early"
    "boot"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, dependencies, ... }:
    let
      inherit (node.file) path size;
      swap_file = path_swap_file { inherit path dependencies; };
      file = file_program swap_file;
      location = location_program swap_file;
      size_presence = size != null;
      file_invocations = optional size_presence (
        process.invocation "${file}/bin/swap-file" [
          path
          size
        ]
      );
      swap_invocation = process.invocation "${util-linux}/bin/swapon" [ path ];
      location_invocation = process.invocation "${location}/bin/swap-location" [
        path
        location_file
      ];
      resumption_invocation =
        process.invocation "${resumption_program}/bin/swap-resumption"
          [
            early_location_file
          ];
      resumption_presence = node.resumption;
      location_work.phases.preparation = [ location_invocation ];
      boot_work.early_files = [
        {
          path = early_location_file;
          source = location_file;
        }
      ];
      early_work = {
        phases.resumption = [ resumption_invocation ];
        contents = [ "${runtimeShellPackage}" ];
      };
      file_probe_text = optionalString size_presence ''
        if [ ! -e "$root"${escapeShellArg path} ]; then
          exit ${toString status.vacancy}
        fi
      '';
      location_probe_text = optionalString resumption_presence ''
        if [ -e "$root"${escapeShellArg path} ] &&
          [ ! -e "$root"${escapeShellArg location_file} ]; then
          exit ${toString status.vacancy}
        fi
      '';
      installation_probe = writeShellApplication {
        name = "swap-probe";
        runtimeInputs = [ coreutils ];
        text = ''
          root="$1"
          ${file_probe_text}${location_probe_text}'';
      };
      file_creation_text = optionalString size_presence ''
        swap-file "$root"${escapeShellArg path} ${escapeShellArg size}
      '';
      location_creation_text = optionalString resumption_presence ''
        swap-location "$root"${escapeShellArg path} "$root"${escapeShellArg location_file}
      '';
      installation_creation = writeShellApplication {
        name = "swap-creation";
        runtimeInputs = [
          file
          location
        ];
        text = ''
          root="$1"
          ${file_creation_text}${location_creation_text}'';
      };
      installation = {
        probe = "${installation_probe}/bin/swap-probe";
        creation = "${installation_creation}/bin/swap-creation";
      };
      installation_presence = size_presence || resumption_presence;
    in
    {
      interface = {
        installation = if installation_presence then installation else null;
        realization = {
          root = [
            {
              phases.start = file_invocations ++ [ swap_invocation ];
              required_paths = [ path ];
            }
          ]
          ++ optional resumption_presence location_work;
          early = [
            (
              (if resumption_presence then early_work else { })
              // {
                required_paths = [ path ];
              }
            )
          ];
          boot = optional resumption_presence boot_work;
        };
      };
    };
}
