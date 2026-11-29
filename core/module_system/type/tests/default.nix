{module_system}: let
  inherit (module_system) structure type;
  disk = structure.closed "disk" {
    label = structure.field type.text {};
    size = structure.field type.integer {default = 5;};
  };
  open_machine = structure.open "machine" {name = structure.field type.text {};};
in [
  {
    name = "a text conforms to the type text";
    outcome = type.errors {
      type = type.text;
      value = "oro";
    };
    expectation = [];
  }
  {
    name = "an integer against the type text is a type mismatch";
    outcome = type.errors {
      type = type.text;
      value = 3;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an element of a list is checked at its index";
    outcome = type.errors {
      type = type.list type.text;
      value = ["a" 2];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [1];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an entry of a map is checked at its key";
    outcome = type.errors {
      type = type.map type.integer;
      value = {
        a = 1;
        b = "two";
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = ["b"];
        expectation = "an integer";
        finding = "a text";
      }
    ];
  }
  {
    name = "nothing conforms to an option";
    outcome = type.errors {
      type = type.option type.text;
      value = null;
    };
    expectation = [];
  }
  {
    name = "the value of an option is checked against its element";
    outcome = type.errors {
      type = type.option type.text;
      value = 4;
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "a text outside an enumeration is a type mismatch";
    outcome = type.errors {
      type = type.enumeration ["bios" "uefi"];
      value = "coreboot";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [];
        expectation = "a text among bios, uefi";
        finding = "a text";
      }
    ];
  }
  {
    name = "a closed structure refuses an unknown field and a missing field without a default";
    outcome = type.errors {
      type = disk;
      value = {colour = "red";};
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["colour"];
        structure_name = "disk";
      }
      {
        variant = "missing_field";
        path = ["label"];
        structure_name = "disk";
      }
    ];
  }
  {
    name = "an open structure refuses a field no extension declares";
    outcome = type.errors {
      type = open_machine;
      value = {
        name = "oro";
        tuner = "radio";
      };
    };
    expectation = [
      {
        variant = "unknown_field";
        path = ["tuner"];
        structure_name = "machine";
      }
    ];
  }
]
