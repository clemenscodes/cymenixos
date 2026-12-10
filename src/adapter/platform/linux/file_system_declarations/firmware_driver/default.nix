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
  mount_points,
}:
let
  device_drivers = device.firmware_drivers or [ ];
  own_images = optional (image_name != null) "${efifs}/lib/efifs/${image_name}";
  mount_point_presence = mount_point: mount_point != null;
  stated_mount_points = filter mount_point_presence mount_points;
  visibility = device_drivers != null && stated_mount_points != [ ];
in
optional visibility (
  contribution cymenixos.ports.system.startup.bootloader {
    firmware_drivers = [
      {
        mount_points = stated_mount_points;
        images = device_drivers ++ own_images;
      }
    ];
  }
)
