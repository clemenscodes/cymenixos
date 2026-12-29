{ cymenixos }:
let
  zfs_presence =
    cymenixos.tree.families."system/storage/pools/partitions/zfs_presence";
  mount_ownership = import ../ownership { inherit cymenixos; };
  mount_probe = import ../mount_probe { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    coreutils
    lib
    writeShellApplication
    zfs
    ;
  inherit (lib)
    escapeShellArg
    optional
    optionalString
    optionals
    ;
  inherit (cymenixos)
    cost
    structure
    type
    ;
  inherit (cymenixos) process;
  inherit (structure) field;
  status = cymenixos.storage.installation_status;
  empty_snapshot = "empty";
  zfs_program = "${zfs}/bin/zfs";
  installation_programs =
    { lifetime, options }:
    let
      option_text = concatStringsSep "," ([ "defaults" ] ++ options);
      renewal_presence = lifetime == "start";
      snapshot_check = ''
        if ! dataset_presence "$dataset@${empty_snapshot}"; then
      '';
      probe = writeShellApplication {
        name = "zfs-file-system-probe";
        runtimeInputs = [ zfs ];
        text = ''
          ${zfs_presence.dataset}dataset="$1"
          if ! dataset_presence "$dataset"; then
            exit ${toString status.vacancy}
          fi
          ${optionalString renewal_presence ''
            ${snapshot_check}  echo "zfs-file-system-probe: $dataset lacks @${empty_snapshot}"
              exit ${toString status.incompleteness}
            fi
          ''}exit ${toString status.conformity}
        '';
      };
      creation = writeShellApplication {
        name = "zfs-file-system-creation";
        runtimeInputs = [ zfs ];
        text = ''
          ${zfs_presence.dataset}dataset="$1"
          if ! dataset_presence "$dataset"; then
            echo "error: zfs-file-system-creation: no dataset $dataset" >&2
            exit 1
          fi
          ${optionalString renewal_presence ''
            ${snapshot_check}  zfs snapshot "$dataset@${empty_snapshot}"
            fi
          ''}        '';
      };
      mount = writeShellApplication {
        name = "zfs-file-system-mount";
        runtimeInputs = [
          coreutils
          zfs
        ];
        text = ''
          dataset="$1"
          root="$2"
          mount_point="$3"
          mkdir --parents "$root$mount_point"
          mount.zfs -o ${option_text} "$dataset" "$root$mount_point"
        '';
      };
    in
    {
      probe = "${probe}/bin/zfs-file-system-probe";
      creation = "${creation}/bin/zfs-file-system-creation";
      mount = "${mount}/bin/zfs-file-system-mount";
    };
in
{
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "root"
    "boot"
    "probes"
  ];
  required_realizations = [ "root" ];
  settings = structure "zfs" {
    lifetime =
      field
        (type.enumeration [
          "installation"
          "start"
        ])
        {
          default = "installation";
          cost = cost.reboot;
        };
  };
  implementation =
    {
      node,
      settings,
      device,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (node) mount_point;
      firmware_driver = "zfs_x64.efi";
      dataset = device.path;
      renewal_presence = settings.lifetime == "start";
      renewal_invocations = optionals renewal_presence [
        (process.invocation zfs_program [
          "rollback"
          "-r"
          "${dataset}@${empty_snapshot}"
        ])
      ];
      installation = installation_programs {
        inherit (settings) lifetime;
        inherit (node) options;
      };
      mount_target = "/sysroot${if mount_point == "/" then "" else mount_point}";
      directory_invocation = process.invocation "${coreutils}/bin/mkdir" [
        "--parents"
        mount_target
      ];
      mount_invocation = process.invocation "${zfs}/bin/mount.zfs" [
        "-o"
        (concatStringsSep "," ([ "defaults" ] ++ node.options))
        dataset
        mount_target
      ];
      dataset_invocations =
        renewal_invocations
        ++ optionals (mount_point != null) [
          directory_invocation
          mount_invocation
        ];
      early_phases =
        if mount_point == "/" then
          { root = dataset_invocations; }
        else
          { mounts = dataset_invocations; };
    in
    {
      interface = {
        format = "zfs";
        device = dataset;
        inherit mount_point installation;
        mount_stage = "initramfs";
        renewed_mount_points = optionals (renewal_presence && mount_point != null) [
          mount_point
        ];
        pool_compatibility = dependencies.subpool.compatibility;
        realization = {
          root = [ { programs = [ zfs ]; } ] ++ mount_ownership node;
          probes = mount_probe {
            format = "zfs";
            inherit mount_point;
            source = if mount_point == "/" then null else dataset;
            owner = node.owner or null;
          };
          early = [
            {
              phases = early_phases;
              mount_points = optional (mount_point != null) mount_point;
            }
          ];
          boot = boot_file_system {
            image_name = firmware_driver;
            inherit device entries;
            mount_stage = "initramfs";
            early_mount = {
              opening = ''
                mount -t zfs -o ro ${escapeShellArg dataset} "$1"
              '';
              closing = ''
                umount "$1"
              '';
            };
            identity = {
              kind = "label";
              value = dependencies.subpool.label;
            };
            mounts = [
              {
                inherit mount_point;
                root = "/${entries.volume}@";
              }
            ];
          };
        };
      };
    };
}
