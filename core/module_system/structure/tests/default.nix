{module_system}: let
  inherit (module_system) cost structure type;
  machine = structure.open "machine" {name = structure.field type.text {};};
  closed_machine = structure.closed "machine" {name = structure.field type.text {};};
  tuner_field = structure.field type.text {default = "radio";};
in [
  {
    name = "a field without a stated cost costs an activation";
    outcome = (structure.field type.text {}).cost.name;
    expectation = "activation";
  }
  {
    name = "a field keeps its stated cost and default";
    outcome = let
      field = structure.field type.integer {
        default = 5;
        cost = cost.installation;
      };
    in {
      cost = field.cost.name;
      inherit (field) default;
    };
    expectation = {
      cost = "installation";
      default = 5;
    };
  }
  {
    name = "an extension adds its field to an open structure";
    outcome = let
      extended = structure.extension machine {tuner = tuner_field;};
    in {
      names = builtins.attrNames extended.fields;
      inherit (extended) declaration_errors;
    };
    expectation = {
      names = ["name" "tuner"];
      declaration_errors = [];
    };
  }
  {
    name = "an extension of a closed structure is a structure closure";
    outcome = (structure.extension closed_machine {tuner = tuner_field;}).declaration_errors;
    expectation = [
      {
        variant = "structure_closure";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
  {
    name = "an extension that adds a field without a default is a default absence";
    outcome = (structure.extension machine {tuner = structure.field type.text {};}).declaration_errors;
    expectation = [
      {
        variant = "default_absence";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
  {
    name = "two extensions that add the same field are a field collision";
    outcome = (structure.extension (structure.extension machine {tuner = tuner_field;}) {tuner = tuner_field;}).declaration_errors;
    expectation = [
      {
        variant = "field_collision";
        structure_name = "machine";
        field_name = "tuner";
      }
    ];
  }
]
