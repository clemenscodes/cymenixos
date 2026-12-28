{ module_system }:
let
  inherit (module_system) cost structure type;
in
[
  {
    name = "a field without a stated cost costs an activation";
    outcome = (structure.field type.text { }).cost.name;
    expectation = "activation";
  }
  {
    name = "a field retains its stated cost and default";
    outcome =
      let
        field = structure.field type.integer {
          default = 5;
          cost = cost.installation;
        };
      in
      {
        cost = field.cost.name;
        inherit (field) default;
      };
    expectation = {
      cost = "installation";
      default = 5;
    };
  }
  {
    name = "a list field is a list of its elements, empty by default";
    outcome =
      let
        field = structure.list_field type.text;
      in
      {
        inherit (field) default;
        cost = field.cost.name;
        element_errors =
          type.errors {
            inherit (field) type;
            value = [ 1 ];
          } != [ ];
      };
    expectation = {
      default = [ ];
      cost = "activation";
      element_errors = true;
    };
  }
]
