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
    outcome = initramfs.adapters.name;
    expectation = "required";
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
    name = "the settings of an initramfs know no modules, which only a system knows";
    outcome = settings_errors { modules.start = [ "virtio_pci" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name =
      "the interface of the initramfs needs its image, and the modules it loads are none by"
      + " default";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = initramfs.interface;
        value = { };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "an error of the start ends the initramfs without a rescue by default";
    outcome = filled.rescue;
    expectation = null;
  }
  {
    name = "a rescue beside the shell is a type mismatch";
    outcome = settings_errors { rescue = "restart"; };
    expectation = [ "type_mismatch" ];
  }
]
