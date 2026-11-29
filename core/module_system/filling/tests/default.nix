{module_system}: let
  inherit (module_system) adapter cost filling port structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
    note = structure.field (type.option type.text) {default = null;};
  };
  machine = structure.closed "machine" {
    disks = structure.field (type.map disk) {default = {};};
    name = structure.field type.text {};
  };
  kernel_port = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
  };
  linux = adapter {
    port = kernel_port;
    name = "linux";
    settings = structure.closed "linux" {version = structure.field type.text {default = "6.18";};};
    implementation = _: {};
  };
in [
  {
    name = "the filling states every default deep in the value";
    outcome = filling {
      type = machine;
      value = {
        name = "oro";
        disks.main = {label = "a";};
      };
    };
    expectation = {
      name = "oro";
      disks.main = {
        label = "a";
        size = 5;
        note = null;
      };
    };
  }
  {
    name = "the filling states the defaults of the settings of a selection";
    outcome =
      (filling {
        type = type.adapter kernel_port;
        value = linux {};
      }).settings;
    expectation = {version = "6.18";};
  }
]
