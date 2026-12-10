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
  inherit (packages.lib) escapeShellArg optionalString;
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
  installation_programs =
    {
      pool_name,
      layout,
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
          if ! pool_presence "$pool_name" && ! zpool import -N -f "$pool_name" >&2; then
            echo "zfs-probe: the members on $* form no pool $pool_name"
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
          zpool create -o ashift=12 -O mountpoint=none -O canmount=off -O compression=zstd \
            -O acltype=posixacl -O xattr=sa -O atime=off "$pool_name" ${layout_words layout}"$@"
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
  };
  implementation = cymenixos.storage.implementation.subpool {
    inherit (ports.system.storage) unlocking;
    implementation =
      {
        node,
        settings,
        dependencies,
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
        volume_device = volume: _: {
          path = "${node.name}/${volume}";
          step = step_name;
          firmware_drivers = null;
        };
        installation = installation_programs {
          pool_name = node.name;
          inherit (settings) layout;
          inherit volumes;
        };
      in
      {
        interface = {
          devices = mapAttrs volume_device volumes;
          volume_kind = "dataset";
          inherit installation;
        };
        contributions = [
          (contribution ports.flavors.startup.kernel {
            modules.sets = [ { path = [ module_set_name ]; } ];
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ zfs ];
          })
          (contribution ports.flavors.startup.initramfs {
            modules.start = [ "zfs" ];
            steps.block_device = [ import_step ];
          })
        ];
      };
  };
}
