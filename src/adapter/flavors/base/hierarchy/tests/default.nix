{ core, platform }:
let
  inherit (builtins) attrNames map;
  inherit (core.module_system) filling type;
  hierarchy = platform.tree.ports.flavors.base.hierarchy;
  errors =
    structure: value:
    map (entry: entry.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  filled = filling {
    type = hierarchy.settings;
    value.programs = [ ];
  };
  without_parameters = removeAttrs interface [ "parameters" ];
  interface = {
    entries = [ ];
    kernel = "kernel";
    initramfs = "initramfs";
    parameters = [ ];
  };
in
[
  {
    name = "every flavor requires a hierarchy";
    outcome = hierarchy.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the hierarchy costs an activation";
    outcome = hierarchy.adapter_cost.name;
    expectation = "activation";
  }
  {
    name =
      "the hierarchy depends on the kernel, the initramfs, the init "
      + "and the userland";
    outcome = attrNames hierarchy.dependencies;
    expectation = [
      "bootloader"
      "init"
      "initramfs"
      "kernel"
      "userland"
    ];
  }
  {
    name = "the hierarchy states no configuration file by default";
    outcome = filled.configuration_files;
    expectation = [ ];
  }
  {
    name = "a configuration file with a path and a source conforms";
    outcome = errors hierarchy.settings {
      programs = [ ];
      configuration_files = [
        {
          path = "/etc/motd";
          source = "/nix/store/motd";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a configuration file without its source misses a field";
    outcome = errors hierarchy.settings {
      programs = [ ];
      configuration_files = [ { path = "/etc/motd"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a program that is text is no derivation";
    outcome = errors hierarchy.settings { programs = [ "bash" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an interface with its entries, images and parameters conforms";
    outcome = errors hierarchy.interface interface;
    expectation = [ ];
  }
  {
    name = "an interface without its parameters misses a field";
    outcome = errors hierarchy.interface without_parameters;
    expectation = [ "field_absence" ];
  }
]
