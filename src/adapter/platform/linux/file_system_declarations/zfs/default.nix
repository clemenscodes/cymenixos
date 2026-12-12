{ cymenixos }:
let
  zfs_presence = import ../../zfs_presence { };
  mount_ownership = import ../ownership { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    coreutils
    lib
    writeShellApplication
    zfs
    ;
  inherit (lib) optionalString optionals;
  inherit (cymenixos)
    contribution
    cost
    structure
    type
    ;
  inherit (cymenixos) process;
  inherit (process) program_step;
  inherit (structure) field;
  status = cymenixos.storage.installation_status;
  empty_snapshot = "empty";
  zfs_program = "${zfs}/bin/zfs";
  mount_predecessors =
    mount_point: if mount_point == "/" then [ "resumption" ] else [ "root" ];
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
            exit ${toString status.absence}
          fi
          ${optionalString renewal_presence ''
            ${snapshot_check}  echo "zfs-file-system-probe: $dataset lacks @${empty_snapshot}"
              exit ${toString status.incompleteness}
            fi
          ''}exit ${toString status.presence}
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
  receivers = [
    cymenixos.ports.flavors.startup.initramfs
    cymenixos.ports.flavors.base.hierarchy
    cymenixos.ports.system.startup.bootloader
  ];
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
      import_predecessors = optionals (device.step != null) [ device.step ];
      renewal_name = "renewal ${dataset}";
      renewal_steps = optionals (settings.lifetime == "start") [
        (program_step renewal_name zfs_program [
          "rollback"
          "-r"
          "${dataset}@${empty_snapshot}"
        ] import_predecessors)
      ];
      renewal_names = map (step: step.name) renewal_steps;
      installation = installation_programs {
        inherit (settings) lifetime;
        inherit (node) options;
      };
      mount_target = "/mnt-root${if mount_point == "/" then "" else mount_point}";
      directory_name = "directory ${mount_target}";
      directory_step = program_step directory_name "${coreutils}/bin/mkdir" [
        "--parents"
        mount_target
      ] (mount_predecessors mount_point);
      mount_invocation = process.invocation "${zfs}/bin/mount.zfs" [
        "-o"
        (concatStringsSep "," ([ "defaults" ] ++ node.options))
        dataset
        mount_target
      ];
      mount_step =
        process.step (cymenixos.storage.mount_step_name mount_point) mount_invocation
          {
            predecessors = [ directory_name ] ++ import_predecessors ++ renewal_names;
          };
      root_steps =
        renewal_steps
        ++ optionals (mount_point != null) [
          directory_step
          mount_step
        ];
    in
    {
      interface = {
        format = "zfs";
        device = dataset;
        inherit mount_point installation;
        mount_plan = "initramfs";
        pool_compatibility = dependencies.subpool.compatibility;
      };
      contributions = [
        (contribution cymenixos.ports.flavors.base.hierarchy {
          programs = [ zfs ];
        })
        (contribution cymenixos.ports.flavors.startup.initramfs {
          steps.root = root_steps;
        })
      ]
      ++ mount_ownership node
      ++ boot_file_system {
        image_name = firmware_driver;
        inherit device entries;
        mount_plan = "initramfs";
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
}
