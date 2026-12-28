{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field;
  kernel_expectation = "an adapter of port startup.kernel of a dependency";
  disk = structure "disk" {
    label = field type.text { };
    size = field type.integer { default = 5; };
  };
  flavors = structure "flavors" {
    default_flavor = field type.entry { };
  };
in
[
  {
    name = "the name of an entry is a text";
    outcome = type.errors {
      type = flavors;
      value = {
        default_flavor = 1;
      };
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "default_flavor" ];
        expectation = "the name of an entry";
        finding = "an integer";
      }
    ];
  }
  {
    name = "a location of adapters admits no value of a setting";
    outcome = type.errors {
      type = type.adapter { key = "startup.kernel"; };
      value = "linux";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ ];
        expectation = kernel_expectation;
        finding = "a text";
      }
    ];
  }
  {
    name = "a port conforms to the type port";
    outcome = type.errors {
      type = type.port;
      value = module_system.port {
        adapters = module_system.cardinality.optional;
        adapter_cost = null;
      };
    };
    expectation = [ ];
  }
  {
    name = "the key of a port is no port";
    outcome = type.errors {
      type = type.port;
      value = "flavors.(flavor).services.message_bus";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ ];
        expectation = "a port";
        finding = "a text";
      }
    ];
  }
  {
    name = "a text conforms to the type text";
    outcome = type.errors {
      type = type.text;
      value = "oro";
    };
    expectation = [ ];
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
        path = [ ];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "an element of a list is checked at its index";
    outcome = type.errors {
      type = type.list type.text;
      value = [
        "a"
        2
      ];
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ 1 ];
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
        path = [ "b" ];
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
    expectation = [ ];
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
        path = [ ];
        expectation = "a text";
        finding = "an integer";
      }
    ];
  }
  {
    name = "a text outside an enumeration is a type mismatch";
    outcome = type.errors {
      type = type.enumeration [
        "bios"
        "uefi"
      ];
      value = "coreboot";
    };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ ];
        expectation = "a text among bios, uefi";
        finding = "a text";
      }
    ];
  }
  {
    name = "a closed structure refuses an unknown field and a missing one";
    outcome = type.errors {
      type = disk;
      value = {
        colour = "red";
      };
    };
    expectation = [
      {
        variant = "field_excess";
        path = [ "colour" ];
        structure_name = "disk";
      }
      {
        variant = "field_absence";
        path = [ "label" ];
        structure_name = "disk";
      }
    ];
  }
]
