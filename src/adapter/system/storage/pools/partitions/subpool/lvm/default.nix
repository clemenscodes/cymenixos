{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) mapAttrs replaceStrings;
  inherit (packages) lvm2 writeText;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  mapper_text = replaceStrings [ "-" ] [ "--" ];
  resize_helper = "${lvm2.scripts}/libexec/lvresize_fs_helper";
  configuration = writeText "lvm.conf" ''
    config {}
    global/lvresize_fs_helper_executable = ${resize_helper}
  '';
in
adapter {
  port = ports.system.storage.pools.partitions.subpool;
  name = "lvm";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
  implementation = core.storage.implementation.partition {
    inherit (ports.system.storage.unlocking) key;
    implementation =
      {
        node,
        dependencies,
        device,
        ...
      }:
      let
        step_name = "subpool ${node.name}";
        device_predecessor =
          if device.step == null then "device_preparation" else device.step;
        activation_invocation =
          process.invocation "${lvm2.bin}/bin/lvm" [
            "vgchange"
            "--activate"
            "y"
            "--sysinit"
            node.name
          ]
          // {
            environment.DM_DISABLE_UDEV = "1";
          };
        activation_step = process.step step_name activation_invocation {
          predecessors = [
            "modules"
            device_predecessor
          ];
        };
        volume_device = volume: _: {
          path = "/dev/mapper/${mapper_text node.name}-${mapper_text volume}";
          step = step_name;
        };
      in
      {
        interface.devices = mapAttrs volume_device dependencies.volumes.entries;
        contributions = [
          (contribution ports.flavors.hardware.devices {
            rules.derivations = [ lvm2.out ];
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ lvm2 ];
            configuration_files = [
              {
                path = "/etc/lvm/lvm.conf";
                source = "${configuration}";
              }
            ];
          })
          (contribution ports.flavors.startup.initramfs {
            modules.start = [
              "dm_mod"
              "dm_snapshot"
            ];
            steps.block_device = [ activation_step ];
          })
        ];
      };
  };
}
