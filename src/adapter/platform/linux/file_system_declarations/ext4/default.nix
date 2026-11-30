{
  core,
  ports,
  packages,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) lib util-linux;
  inherit (lib) optional optionals;
  inherit (core.module_system) contribution;
  inherit (core) process;
  retry = core.storage.device_retry;
  mount = "${util-linux}/bin/mount";
in
{
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, device, ... }:
    let
      inherit (node) mount_point options;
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
      root_contribution = contribution ports.flavors.startup.initramfs {
        modules.start = [ "ext4" ];
        steps.root = [ root_step ];
      };
      mount_contribution = contribution ports.flavors.base.hierarchy {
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
      };
      inherit contributions;
    };
}
