{module_system}: let
  inherit (module_system) adapter cost port record structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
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
    name = "a field at its default is no part of the record";
    outcome =
      record.text {
        type = disk;
        value = {label = "main";};
      }
      == record.text {
        type = disk;
        value = {
          label = "main";
          size = 5;
        };
      };
    expectation = true;
  }
  {
    name = "a structure records its name and its significant fields in their order";
    outcome = record.text {
      type = disk;
      value = {
        size = 7;
        label = "main";
      };
    };
    expectation = ''"disk"{"label":"main","size":7}'';
  }
  {
    name = "a selection records its port, its adapter and its settings";
    outcome = record.text {
      type = type.adapter kernel_port;
      value = linux {version = "6.12";};
    };
    expectation = ''"startup.kernel/linux"("startup.kernel/linux"{"version":"6.12"})'';
  }
  {
    name = "a digest is a SHA-256 in hexadecimal";
    outcome = builtins.stringLength (record.digest {
      type = disk;
      value = {label = "main";};
    });
    expectation = 64;
  }
]
