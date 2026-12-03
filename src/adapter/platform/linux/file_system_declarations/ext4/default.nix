{ cymenixos }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    coreutils
    e2fsprogs
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib) optional optionals;
  inherit (cymenixos) contribution;
  inherit (cymenixos) process;
  retry = cymenixos.storage.device_retry;
  mount = "${util-linux}/bin/mount";
  writer_program =
    label:
    writeShellApplication {
      name = "ext4-writer";
      runtimeInputs = [
        coreutils
        e2fsprogs
      ];
      text = ''
        directory="$1"
        file="$2"
        chown --recursive 0:0 "$directory"
        mke2fs -q -t ext4 -d "$directory" -L "${label}" "$file"
      '';
    };
in
{
  receivers = [
    cymenixos.ports.flavors.startup.initramfs
    cymenixos.ports.flavors.base.hierarchy
  ];
  implementation =
    {
      node,
      device,
      entries,
      ...
    }:
    let
      inherit (node) mount_point options;
      label = entries.volume or entries.partition;
      writer = writer_program label;
      option_arguments = optionals (options != [ ]) [
        "--options"
        (concatStringsSep "," options)
      ];
      device_predecessors = optional (device.step != null) device.step;
      root_arguments = [
        "--types"
        "ext4"
      ]
      ++ option_arguments
      ++ [
        device.path
        "/mnt-root"
      ];
      root_invocation = process.invocation mount root_arguments;
      root_step = process.step "root" root_invocation {
        predecessors = [ "resumption" ] ++ device_predecessors;
        inherit retry;
      };
      mount_arguments = [
        "--mkdir"
        "--types"
        "ext4"
      ]
      ++ option_arguments
      ++ [
        device.path
        mount_point
      ];
      mount_invocation = process.invocation mount mount_arguments;
      mount_step = process.step "mount ${mount_point}" mount_invocation {
        predecessors = [ "activation" ];
        inherit retry;
      };
      root_contribution = contribution cymenixos.ports.flavors.startup.initramfs {
        modules.start = [ "ext4" ];
        steps.root = [ root_step ];
      };
      mount_contribution = contribution cymenixos.ports.flavors.base.hierarchy {
        steps.start = [ mount_step ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      contributions =
        optional root_presence root_contribution
        ++ optional mount_presence mount_contribution;
    in
    {
      interface = {
        format = "ext4";
        device = device.path;
        inherit mount_point;
        subvolumes = { };
        writer = "${writer}/bin/ext4-writer";
      };
      inherit contributions;
    };
}
