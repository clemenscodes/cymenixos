{ cymenixos, ... }:
let
  inherit (cymenixos.linux) zfs_presence;
  inherit (builtins)
    attrNames
    listToAttrs
    mapAttrs
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages.lib)
    concatStrings
    escapeShellArg
    mapAttrsToList
    optional
    optionalString
    ;
  inherit (packages)
    aggregateModules
    coreutils
    kmod
    linux
    linuxPackagesFor
    util-linux
    writeShellApplication
    zfs
    ;
  inherit (structure) field;
  zfs_properties = structure "zfs properties" {
    pool = field (type.map type.text) { default = { }; };
    file_system = field (type.map type.text) { default = { }; };
  };
  module_set_name = zfs.kernelModuleAttribute;
  module_tree = aggregateModules [
    linux.modules
    (linuxPackagesFor linux).${module_set_name}
  ];
  status = cymenixos.storage.installation_status;
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  runtime_inputs = [
    coreutils
    kmod
    signature_probe
    zfs
  ];
  module_text = ''
    if [ ! -e /sys/module/zfs ]; then
      if ! modprobe --quiet zfs; then
        modprobe --dirname ${module_tree} zfs
      fi
    fi
  '';
  pool_text = pool_name: ''
    pool_name=${escapeShellArg pool_name}
    ${module_text}${zfs_presence.pool}
  '';
  layout_words = layout: optionalString (layout != null) "${layout} ";
  compatibility_directory = "/etc/zfs/compatibility.d";
  compatibility_files.grub = ./foreign_code/grub;
  compatibility_text =
    compatibility:
    optionalString (compatibility != null) ''
      install -D --mode=0644 ${compatibility_files.${compatibility}} \
        "${compatibility_directory}/${compatibility}"
    '';
  compatibility_words =
    compatibility:
    optionalString (compatibility != null) "-o compatibility=${compatibility} ";
  property_words =
    option: values:
    let
      property_word = name: value: "${option} ${escapeShellArg "${name}=${value}"} ";
    in
    concatStrings (mapAttrsToList property_word values);
  installation_programs =
    {
      pool_name,
      layout,
      compatibility,
      properties,
      volumes,
    }:
    let
      names = attrNames volumes;
      probe = writeShellApplication {
        name = "zfs-probe";
        runtimeInputs = runtime_inputs;
        text = ''
          ${pool_text pool_name}absent_count=0
          for device in "$@"; do
            if signature-probe "$device" zfs_member; then
              device_status=0
            else
              device_status=$?
            fi
            if [ "$device_status" -eq ${toString status.contradiction} ]; then
              exit "$device_status"
            fi
            if [ "$device_status" -eq ${toString status.absence} ]; then
              absent_count=$((absent_count + 1))
            fi
          done
          if [ "$absent_count" -eq "$#" ]; then
            exit ${toString status.absence}
          fi
          if [ "$absent_count" -gt 0 ]; then
            echo "zfs-probe: $absent_count of $# devices lack a member of $pool_name"
            exit ${toString status.contradiction}
          fi
          probe_import=0
          if ! pool_presence "$pool_name"; then
            search_arguments=()
            for device in "$@"; do
              search_arguments+=(-d "$device")
            done
            if ! zpool import -N -f "''${search_arguments[@]}" "$pool_name" >&2; then
              echo "zfs-probe: the members on $* form no pool $pool_name"
              exit ${toString status.contradiction}
            fi
            probe_import=1
          fi
          stated_devices=()
          for device in "$@"; do
            stated_devices+=("$(readlink --canonicalize "$device")")
          done
          pool_listing=$(zpool list -v -H -P -L -o name "$pool_name")
          pool_devices=()
          while read -r vdev_name; do
            case "$vdev_name" in
            /*) pool_devices+=("$vdev_name") ;;
            esac
          done <<< "$pool_listing"
          stated_text=$(printf '%s\n' "''${stated_devices[@]}" | sort)
          pool_text=$(printf '%s\n' "''${pool_devices[@]}" | sort)
          if [ "$stated_text" != "$pool_text" ]; then
            echo "zfs-probe: pool $pool_name on ''${pool_devices[*]}, not on ''${stated_devices[*]}"
            if [ "$probe_import" -eq 1 ]; then
              zpool export "$pool_name"
            fi
            exit ${toString status.contradiction}
          fi
          exit ${toString status.presence}
        '';
      };
      creation = writeShellApplication {
        name = "zfs-creation";
        runtimeInputs = runtime_inputs;
        text = ''
          ${pool_text pool_name}if pool_presence "$pool_name"; then
            exit 0
          fi
          for device in "$@"; do
            if signature-probe "$device" zfs_member; then
              member_status=0
            else
              member_status=$?
            fi
            if [ "$member_status" -ne ${toString status.absence} ]; then
              echo "error: zfs-creation: $device is not empty, refused" >&2
              exit 1
            fi
          done
          ${compatibility_text compatibility}zpool create \
            ${property_words "-o" properties.pool}${compatibility_words compatibility}\
            ${property_words "-O" properties.file_system}\
            -O mountpoint=none -O canmount=off "$pool_name" ${layout_words layout}"$@"
        '';
      };
      opening = writeShellApplication {
        name = "zfs-opening";
        runtimeInputs = runtime_inputs;
        text = ''
          ${pool_text pool_name}if ! pool_presence "$pool_name"; then
            zpool import -N -f "$pool_name"
          fi
        '';
      };
      closing = writeShellApplication {
        name = "zfs-closing";
        runtimeInputs = runtime_inputs ++ [ util-linux ];
        text = ''
          ${pool_text pool_name}mounted_sources=$(
            findmnt --noheadings --list --output SOURCE --types zfs
          ) || mounted_sources=""
          while IFS= read -r mounted_source; do
            case "$mounted_source" in
            "$pool_name" | "$pool_name"/*)
              exit 0
              ;;
            esac
          done <<< "$mounted_sources"
          if pool_presence "$pool_name"; then
            zpool export "$pool_name"
            echo "zfs-closing: $pool_name exported"
          fi
        '';
      };
      volume_probe = writeShellApplication {
        name = "zfs-volume-probe";
        runtimeInputs = runtime_inputs;
        text = ''
          dataset="$1"
          ${zfs_presence.dataset}if dataset_presence "$dataset"; then
            exit ${toString status.presence}
          fi
          exit ${toString status.absence}
        '';
      };
      volume_creation = writeShellApplication {
        name = "zfs-volume-creation";
        runtimeInputs = runtime_inputs;
        text = ''
          dataset="$1"
          ${zfs_presence.dataset}if ! dataset_presence "$dataset"; then
            zfs create -o mountpoint=legacy "$dataset"
          fi
        '';
      };
      growth = writeShellApplication {
        name = "zfs-growth";
        runtimeInputs = runtime_inputs;
        text = ''
          ${pool_text pool_name}for device in "$@"; do
            zpool online -e "$pool_name" "$device"
          done
        '';
      };
      free_space = writeShellApplication {
        name = "zfs-free-space";
        runtimeInputs = runtime_inputs;
        text = ''
          ${pool_text pool_name}zpool list -H -p -o free "$pool_name"
        '';
      };
      volume_installation = name: {
        inherit name;
        value = {
          probe = "${volume_probe}/bin/zfs-volume-probe";
          creation = "${volume_creation}/bin/zfs-volume-creation";
        };
      };
    in
    {
      probe = "${probe}/bin/zfs-probe";
      creation = "${creation}/bin/zfs-creation";
      opening = "${opening}/bin/zfs-opening";
      closing = "${closing}/bin/zfs-closing";
      growth = "${growth}/bin/zfs-growth";
      free_space = "${free_space}/bin/zfs-free-space";
      volumes = listToAttrs (map volume_installation names);
    };
in
adapter {
  port = ports.system.storage.pools.partitions.subpool;
  name = "zfs";
  receivers = [
    ports.flavors.startup.kernel
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  settings = structure "zfs" {
    layout =
      field
        (type.option (
          type.enumeration [
            "mirror"
            "raidz1"
            "raidz2"
            "raidz3"
          ]
        ))
        {
          default = null;
          cost = cymenixos.cost.installation;
        };
    compatibility = field (type.option (type.enumeration [ "grub" ])) {
      default = null;
      cost = cymenixos.cost.installation;
    };
    properties = field zfs_properties {
      default = {
        pool = { };
        file_system = { };
      };
      cost = cymenixos.cost.installation;
    };
  };
  implementation = cymenixos.storage.implementation.subpool {
    inherit (ports.system.storage) unlocking;
    implementation =
      {
        node,
        settings,
        dependencies,
        device,
        device_step,
        step_name,
        ...
      }:
      let
        device_predecessor =
          if device_step == null then "device_preparation" else device_step;
        import_invocation = process.invocation "${zfs}/bin/zpool" [
          "import"
          "-N"
          "-f"
          node.name
        ];
        import_step = process.step step_name import_invocation {
          predecessors = [
            "modules"
            device_predecessor
          ];
          retry = cymenixos.storage.device_retry;
        };
        volumes = dependencies.volumes.entries;
        container_drivers = if device == null then null else device.firmware_drivers;
        container_boot_device =
          if device == null then null else device.boot_device or null;
        volume_device = volume: _: {
          path = "${node.name}/${volume}";
          step = step_name;
          firmware_drivers = container_drivers;
          boot_device = container_boot_device;
        };
        installation = installation_programs {
          pool_name = node.name;
          inherit (settings) layout compatibility properties;
          inherit volumes;
        };
      in
      {
        interface = {
          devices = mapAttrs volume_device volumes;
          volume_kind = "dataset";
          label = node.name;
          inherit (settings) compatibility;
          inherit installation;
        };
        contributions = [
          (contribution ports.flavors.startup.kernel {
            modules.sets = [ { path = [ module_set_name ]; } ];
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ zfs ];
            configuration_files = optional (settings.compatibility != null) {
              path = "${compatibility_directory}/${settings.compatibility}";
              source = "${compatibility_files.${settings.compatibility}}";
            };
          })
          (contribution ports.flavors.startup.initramfs {
            modules.start = [ "zfs" ];
            steps.block_device = [ import_step ];
          })
        ];
      };
  };
}
