{ fixture, platform, ... }:
let
  inherit (builtins) attrNames match;
  linux = platform.cymenixos.tree.nodes."system/platform".adapters.linux;
  machine = fixture.machine { };
in
[
  {
    name = "the adapter linux is built for the interface linux and reads its channels";
    outcome = {
      inherit (linux) kernel_interfaces;
      channels = attrNames linux.dependencies.realizations;
    };
    expectation = {
      kernel_interfaces = [ "linux" ];
      channels = [
        "bootloader"
        "home"
        "initramfs"
        "root"
      ];
    };
  }
  {
    name = "a machine of the platform linux composes its generation with every flavor";
    outcome = {
      inherit (machine) errors default_flavor;
      flavors = attrNames machine.flavors;
      generation = match ".*-generation" "${machine.generation}" != null;
    };
    expectation = {
      errors = [ ];
      default_flavor = "console";
      flavors = [ "console" ];
      generation = true;
    };
  }
  {
    name = "the boot entry of a flavor activates the flavor of its generation";
    outcome =
      match ".*init=/nix/store/[a-z0-9]+-generation/flavors/console/activation.*" (
        toString machine.flavors.console.parameters
      ) != null;
    expectation = true;
  }
]
