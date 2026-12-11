{ cymenixos }:
let
  inherit (builtins) filter;
  inherit (cymenixos) contribution;
  inherit (cymenixos.packages) efifs;
  inherit (cymenixos.packages.lib) optional;
in
{
  image_name,
  device,
  entries,
  mounts,
  mount_plan ? "start",
  identity ? null,
}:
let
  device_drivers = device.firmware_drivers or [ ];
  own_images = optional (image_name != null) "${efifs}/lib/efifs/${image_name}";
  firmware_drivers =
    if device_drivers == null then null else device_drivers ++ own_images;
  mount_presence = mount: mount.mount_point != null;
  stated_mounts = filter mount_presence mounts;
  file_system = mount: {
    inherit (mount) mount_point root;
    inherit
      firmware_drivers
      mount_plan
      entries
      identity
      ;
    boot_device = device.boot_device or null;
  };
in
optional (stated_mounts != [ ]) (
  contribution cymenixos.ports.system.startup.bootloader {
    file_systems = map file_system stated_mounts;
  }
)
