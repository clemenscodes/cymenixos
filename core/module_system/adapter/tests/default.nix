{module_system}: let
  inherit (module_system) adapter cost port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    settings = structure.closed "bootloader" {menu_timeout = structure.field type.integer {default = 5;};};
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    settings = structure.closed "grub_bios" {package = structure.field type.text {default = "grub";};};
    implementation = _: {};
  };
in [
  {
    name = "a port without settings, interface, dependencies and reception states empty ones";
    outcome = let
      bare_port = port {
        name = "startup.kernel";
        adapter_cost = cost.reboot;
      };
    in {
      settings = builtins.attrNames bare_port.settings.fields;
      interface = builtins.attrNames bare_port.interface.fields;
      inherit (bare_port) dependencies reception;
    };
    expectation = {
      settings = [];
      interface = [];
      dependencies = {};
      reception = null;
    };
  }
  {
    name = "an adapter takes the settings of its port and its own in one structure";
    outcome = builtins.attrNames grub.settings.fields;
    expectation = ["menu_timeout" "package"];
  }
  {
    name = "an adapter that declares a setting of its port is a field collision";
    outcome =
      (adapter {
        port = bootloader_port;
        name = "limine";
        settings = structure.closed "limine" {menu_timeout = structure.field type.integer {};};
        implementation = _: {};
      }).declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        structure_name = "startup.bootloader/limine";
        field_name = "menu_timeout";
      }
    ];
  }
  {
    name = "a dependency that is no place of adapters is a dependency shape";
    outcome =
      (adapter {
        port = bootloader_port;
        name = "limine";
        dependencies = {timeout = type.integer;};
        implementation = _: {};
      }).declaration_errors;
    expectation = [
      {
        variant = "dependency_shape";
        port_name = "startup.bootloader";
        adapter_name = "limine";
        dependency_name = "timeout";
      }
    ];
  }
  {
    name = "a call of an adapter with its settings is a selection";
    outcome = let
      selection = grub {menu_timeout = 3;};
    in {
      inherit (selection) module_system_variant settings;
      adapter_name = selection.adapter.name;
    };
    expectation = {
      module_system_variant = "selection";
      settings = {menu_timeout = 3;};
      adapter_name = "grub_bios";
    };
  }
]
