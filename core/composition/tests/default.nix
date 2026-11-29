{core}: let
  inherit (core) authority composition;
  inherit (core.module_system) cost port structure type;
  bootloader_port = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
  };
  stray_port = port {
    name = "stray";
    adapter_cost = cost.activation;
  };
  domain = composition {
    environment_extensions = [{fields.bootloader = structure.field (type.option (type.adapter bootloader_port)) {default = null;};}];
    machine_extensions = [{fields.strays = structure.field (type.list (type.adapter stray_port)) {default = [];};}];
  };
in [
  {
    name = "a place of the machine in an environment is an authority mismatch, and a place without a marker an authority absence";
    outcome = domain.declaration_errors;
    expectation = [
      {
        variant = "authority_mismatch";
        structure_name = "environment";
        field_name = "bootloader";
        port_name = "startup.bootloader";
        expectation = "an account";
        finding = "the machine";
      }
      {
        variant = "authority_absence";
        structure_name = "machine";
        field_name = "strays";
        port_name = "stray";
      }
    ];
  }
  {
    name = "the machine has its accounts and its authorization beside the fields of its extensions";
    outcome = builtins.attrNames domain.machine.fields;
    expectation = ["accounts" "authorization" "strays"];
  }
]
