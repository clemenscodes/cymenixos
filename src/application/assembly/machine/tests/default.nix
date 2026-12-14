{ core }:
let
  inherit (core) authority;
  inherit (core.module_system)
    adapter
    cardinality
    cost
    port
    structure
    tree
    type
    ;
  inherit (structure) field;
  machine_assembly = import ../. { inherit core; };
  directory = declaration: children: {
    inherit declaration children;
    description = null;
  };
  scope = directory null;
  machine_marker = [ authority.machine_marker ];
  account_marker = [ authority.account_marker ];
  bootloader_port =
    markers:
    port {
      adapters = cardinality.required;
      adapter_cost = cost.migration;
      inherit markers;
      settings = structure "bootloader" {
        timeout = field type.integer { default = 5; };
      };
      interface = structure "bootloader interface" {
        menu = field type.text { };
      };
    };
  bootloader_root =
    markers: system_directories:
    scope {
      system = scope (
        {
          bootloader = directory (bootloader_port markers) {
            grub = directory (adapter {
              port = (tree (bootloader_root markers { })).ports.system.bootloader;
              name = "grub";
              implementation = { node, ... }: {
                interface.menu = "timeout=${toString node.timeout}";
              };
            }) { };
          };
        }
        // system_directories
      );
    };
  checked_tree = tree (bootloader_root machine_marker { });
  stray_tree = tree (
    bootloader_root machine_marker {
      stray = directory { } { };
    }
  );
  account_tree = tree (bootloader_root account_marker { });
  assembled =
    machine_tree: configuration:
    machine_assembly {
      tree = machine_tree;
      inherit configuration;
    };
  descriptions = outcome: map core.error.description outcome.errors;
in
[
  {
    name = "a machine assembles and yields the interfaces of its nodes";
    outcome =
      (assembled checked_tree {
        system.bootloader = {
          adapter = "grub";
          timeout = 3;
        };
      }).interfaces."system.bootloader".menu;
    expectation = "timeout=3";
  }
  {
    name = "an error of the tree ends the assembly once, before the configuration";
    outcome = descriptions (
      assembled stray_tree { system.bootloader.adapter = "grub"; }
    );
    expectation = [
      "src/system/stray: neither port, adapter nor recursion"
    ];
  }
  {
    name = "a port of the machine with the marker of an account ends the assembly";
    outcome =
      map (error: error.variant)
        (assembled account_tree { system.bootloader.adapter = "grub"; }).errors;
    expectation = [ "authority_mismatch" ];
  }
  {
    name = "an error of the configuration ends the assembly";
    outcome = descriptions (
      assembled checked_tree {
        system = {
          bootloader.adapter = "grub";
          terminal.adapter = "serial";
        };
      }
    );
    expectation = [
      "system.terminal: no such key below system"
    ];
  }
]
