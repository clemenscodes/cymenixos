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
  node = {
    modules = {
      start = [ "virtio_pci" ];
      demand = [ ];
    };
    rescue = "omission";
  };
  image =
    stated_node: contributions:
    (adapter.implementation {
      node = stated_node;
      dependencies.kernel.modules = cymenixos.packages.linux.modules;
      inherit contributions;
    }).interface.image;
  empty = image node [ ];
  step = {
    name = "console_keyboard";
    invocation = process.invocation "/bin/loadkeys" [ "de" ];
    predecessors = [ "devices" ];
  };
in
[
  {
    name = "the cpio archive has no setting of its own";
    outcome = filling {
      type = adapter.settings;
      value = { };
    };
    expectation = { };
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
      image (
        node
        // {
          modules = {
            start = [ ];
            demand = [ ];
          };
        }
      ) [ ] == empty;
    expectation = false;
  }
  {
    name = "a module to demand changes the image";
    outcome =
      image (
        node
        // {
          modules = {
            start = [ "virtio_pci" ];
            demand = [ "dm_crypt" ];
          };
        }
      ) [ ] == empty;
    expectation = false;
  }
  {
    name = "the rescue shell on the console changes the image";
    outcome = image (node // { rescue = "shell"; }) [ ] == empty;
    expectation = false;
  }
  {
    name = "a contributed step of the console changes the image";
    outcome = image node [ { steps.console = [ step ]; } ] == empty;
    expectation = false;
  }
  {
    name = "a contributed module to start changes the image";
    outcome = image node [ { modules.start = [ "ahci" ]; } ] == empty;
    expectation = false;
  }
  {
    name = "a contributed module that the node states changes no image";
    outcome = image node [ { modules.start = [ "virtio_pci" ]; } ] == empty;
    expectation = true;
  }
]
