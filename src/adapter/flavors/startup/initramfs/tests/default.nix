{ cymenixos, ... }:
let
  inherit (builtins) attrNames map;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.startup) initramfs;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = initramfs.settings;
        inherit value;
      }
    );
  filled = filling {
    type = initramfs.settings;
    value = { };
  };
in
[
  {
    name = "every flavor requires an initramfs";
    outcome = initramfs.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the initramfs costs a reboot";
    outcome = initramfs.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the initramfs depends on the kernel alone";
    outcome = attrNames initramfs.dependencies;
    expectation = [ "kernel" ];
  }
  {
    name = "an initramfs starts and demands no module by default";
    outcome = filled.modules;
    expectation = {
      start = [ ];
      demand = [ ];
    };
  }
  {
    name = "modules to start and to demand conform";
    outcome = settings_errors {
      modules = {
        start = [ "virtio_pci" ];
        demand = [ "dm_crypt" ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a module that is a number is no text";
    outcome = settings_errors { modules.start = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a module list the initramfs does not declare is refused";
    outcome = settings_errors { modules.remove = [ "ahci" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the initramfs has its image and its modules";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = initramfs.interface;
        value = { };
      }
    );
    expectation = [
      "field_absence"
      "field_absence"
    ];
  }
  {
    name = "an error of the start ends the initramfs without a rescue by default";
    outcome = filled.rescue;
    expectation = "omission";
  }
  {
    name = "a rescue beside the omission and the shell is a type mismatch";
    outcome = settings_errors { rescue = "restart"; };
    expectation = [ "type_mismatch" ];
  }
]
