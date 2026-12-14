{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  platform = cymenixos.ports.system.platform;
in
[
  {
    name = "a machine requires its platform, whose change installs it anew";
    outcome = {
      adapters = platform.adapters.name;
      cost = platform.adapter_cost.name;
      markers = map (marker: marker.name) platform.markers;
    };
    expectation = {
      adapters = "required";
      cost = "installation";
      markers = [ "authority.machine" ];
    };
  }
  {
    name = "the platform reads the start, the accounts, the homes and the disks of the machine";
    outcome = attrNames platform.dependencies;
    expectation = [
      "account_services"
      "authorizations"
      "disks"
      "flavors"
      "initramfs"
      "inits"
      "kernels"
      "users"
    ];
  }
  {
    name = "the interface of the platform is the composed machine";
    outcome = attrNames platform.interface.fields;
    expectation = [
      "bootloader"
      "command"
      "default_flavor"
      "flavor_order"
      "flavors"
      "generation"
      "homes"
      "manifests"
    ];
  }
  {
    name = "the platform names no adapter, so every platform reads the same ports";
    outcome = platform.settings.fields;
    expectation = { };
  }
]
