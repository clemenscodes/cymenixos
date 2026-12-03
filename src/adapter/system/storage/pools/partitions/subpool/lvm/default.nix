{ cymenixos, ... }:
let
  inherit (builtins) mapAttrs readFile replaceStrings;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (packages.lib) escapeShellArg;
  inherit (packages)
    coreutils
    device_mapper_rules
    gzip
    lvm2
    writeShellApplication
    writeText
    ;
  mapper_text = replaceStrings [ "-" ] [ "--" ];
  resize_helper = "${lvm2.scripts}/libexec/lvresize_fs_helper";
  configuration = writeText "lvm.conf" ''
    config {}
    global/lvresize_fs_helper_executable = ${resize_helper}
  '';
  writer_program =
    group_name:
    writeShellApplication {
      name = "lvm-writer";
      runtimeInputs = [
        coreutils
        gzip
      ];
      text = "group_name=${escapeShellArg group_name}\n" + readFile ./writer.sh;
    };
  overhead_mebibytes = 5;
in
adapter {
  port = ports.system.storage.pools.partitions.subpool;
  name = "lvm";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
  implementation = cymenixos.storage.implementation.partition {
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
        activation_invocation = process.invocation "${lvm2.bin}/bin/lvm" [
          "vgchange"
          "--activate"
          "y"
          "--sysinit"
          "--config"
          "activation { udev_sync = 0 udev_rules = 0 }"
          node.name
        ];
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
        interface = {
          devices = mapAttrs volume_device dependencies.volumes.entries;
          writer = {
            program = "${writer_program node.name}/bin/lvm-writer";
            overhead = overhead_mebibytes * 1048576;
          };
        };
        contributions = [
          (contribution ports.flavors.hardware.devices {
            rules.derivations = [ device_mapper_rules ];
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
