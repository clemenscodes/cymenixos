{ module_system }:
let
  inherit (builtins) attrNames;
  inherit (module_system)
    adapter
    cardinality
    cost
    port
    structure
    type
    ;
  kernel_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.reboot;
  };
  bootloader_port = port {
    adapters = cardinality.optional;
    adapter_cost = cost.migration;
    dependencies = {
      kernel = type.adapter kernel_port;
    };
    settings = structure "bootloader" {
      menu_timeout = structure.field type.integer { default = 5; };
    };
  };
  grub = adapter {
    port = bootloader_port;
    name = "grub_bios";
    settings = structure "grub_bios" {
      package = structure.field type.text { default = "grub"; };
    };
    implementation = _: { };
  };
in
[
  {
    name =
      "a port without settings, collection, interface, "
      + "dependencies and reception states empty ones and is optional";
    outcome =
      let
        bare_port = port {
          adapters = cardinality.optional;
          adapter_cost = cost.reboot;
        };
      in
      {
        settings = attrNames bare_port.settings.fields;
        collection = attrNames bare_port.collection.fields;
        interface = attrNames bare_port.interface.fields;
        presence = bare_port.presence.name;
        inherit (bare_port) dependencies reception entry;
      };
    expectation = {
      settings = [ ];
      collection = [ ];
      interface = [ ];
      presence = "option";
      dependencies = { };
      reception = null;
      entry = null;
    };
  }
  {
    name = "an adapter has settings of its own, apart from those of its port";
    outcome = attrNames grub.settings.fields;
    expectation = [ "package" ];
  }
  {
    name = "an adapter takes the dependencies of its port";
    outcome = attrNames grub.dependencies;
    expectation = [ "kernel" ];
  }
  {
    name = "a dependency an adapter repeats from its port is a field collision";
    outcome =
      (adapter {
        port = bootloader_port;
        name = "limine";
        dependencies = {
          kernel = type.adapter kernel_port;
        };
        implementation = _: { };
      }).declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        structure_name = "limine dependencies";
        field_name = "kernel";
      }
    ];
  }
]
