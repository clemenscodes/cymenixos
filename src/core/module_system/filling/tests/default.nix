{ module_system }:
let
  inherit (module_system) filling structure type;
  disk = structure "disk" {
    label = structure.field type.text { };
    size = structure.field type.integer { default = 5; };
    note = structure.field (type.option type.text) { default = null; };
  };
  machine = structure "machine" {
    disks = structure.field (type.map disk) { default = { }; };
    name = structure.field type.text { };
  };
in
[
  {
    name = "the filling states every default deep in the value";
    outcome = filling {
      type = machine;
      value = {
        name = "oro";
        disks.main = {
          label = "a";
        };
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
    name = "a default structure is filled with the defaults of its fields";
    outcome = filling {
      type = structure "controller" {
        settings = structure.field (structure "controller settings" {
          mode = structure.field type.text { default = "dual"; };
          power = structure.field type.boolean { default = true; };
        }) { default = { }; };
      };
      value = { };
    };
    expectation = {
      settings = {
        mode = "dual";
        power = true;
      };
    };
  }
]
