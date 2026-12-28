{ cymenixos, ... }:
let
  inherit (builtins) match;
  inherit (cymenixos) filling process type;
  adapter = cymenixos.tree.nodes."flavors/startup/initramfs".adapters.cpio;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  node.rescue = null;
  settings.modules = {
    start = [ "virtio_pci" ];
    demand = [ ];
  };
  kernel_offer = {
    path = [ "kernel" ];
    entry_names = { };
    value.modules = cymenixos.packages.linux.modules;
  };
  early_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  stated_image =
    stated_node: stated_settings: early_values:
    (adapter.implementation {
      node = stated_node;
      settings = stated_settings;
      dependencies.realizations = {
        early = map early_offer early_values;
        kernel = [ kernel_offer ];
      };
    }).interface.image;
  stated_modules =
    early_values:
    (adapter.implementation {
      inherit node settings;
      dependencies.realizations = {
        early = map early_offer early_values;
        kernel = [ kernel_offer ];
      };
    }).interface.modules;
  image = stated_node: stated_image stated_node settings;
  module_image = stated_image node;
  empty = image node [ ];
  keyboard_invocation = process.invocation "/bin/loadkeys" [ "de" ];
  opening_work = {
    location = [ "system" ];
    stage = "opening";
    invocations = [ (process.invocation "/bin/cryptsetup" [ "open" ]) ];
  };
in
[
  {
    name = "the cpio archive starts and demands no module by default";
    outcome = filling {
      type = adapter.settings;
      value = { };
    };
    expectation.modules = {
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
    name = "a module list the cpio archive does not declare is refused";
    outcome = settings_errors { modules.remove = [ "ahci" ]; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a setting of the cpio archive is refused";
    outcome = settings_errors { compression = "zstd"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the image of the initramfs is the initrd of a compressed archive";
    outcome = match "/nix/store/[a-z0-9]+-initrd/initrd" empty;
    expectation = [ ];
  }
  {
    name = "a module to start changes the image";
    outcome =
      module_image {
        modules = {
          start = [ ];
          demand = [ ];
        };
      } [ ] == empty;
    expectation = false;
  }
  {
    name = "a module to demand changes the image";
    outcome =
      module_image {
        modules = {
          start = [ "virtio_pci" ];
          demand = [ "dm_crypt" ];
        };
      } [ ] == empty;
    expectation = false;
  }
  {
    name = "the rescue shell on the console changes the image";
    outcome = image (node // { rescue = "shell"; }) [ ] == empty;
    expectation = false;
  }
  {
    name = "an offered invocation of the console changes the image";
    outcome = image node [ { phases.console = [ keyboard_invocation ]; } ] == empty;
    expectation = false;
  }
  {
    name = "an offered work of a block device changes the image";
    outcome = image node [ { phases.block_device = [ opening_work ]; } ] == empty;
    expectation = false;
  }
  {
    name = "a offered module to start changes the image";
    outcome = image node [ { modules.start = [ "ahci" ]; } ] == empty;
    expectation = false;
  }
  {
    name = "a offered module that the settings state changes no image";
    outcome = image node [ { modules.start = [ "virtio_pci" ]; } ] == empty;
    expectation = true;
  }
  {
    name = "the cpio archive offers the directory of its modules in the channel initramfs";
    outcome = {
      inherit (adapter) realizations;
      modules =
        match "/nix/store/[a-z0-9]+-[^/]+"
          (builtins.head
            (adapter.implementation {
              inherit node settings;
              dependencies.realizations = {
                early = [ ];
                kernel = [ kernel_offer ];
              };
            }).interface.realization.initramfs
          ).modules;
    };
    expectation = {
      realizations = [ "initramfs" ];
      modules = [ ];
    };
  }
  {
    name =
      "the interface names every module the archive starts or demands, overlay for the tree of"
      + " the flavor, its own and those of the early work, once";
    outcome = stated_modules [
      {
        modules = {
          start = [ "virtio_blk" ];
          demand = [
            "ahci"
            "virtio_pci"
          ];
        };
      }
    ];
    expectation = [
      "overlay"
      "virtio_pci"
      "virtio_blk"
      "ahci"
    ];
  }
]
