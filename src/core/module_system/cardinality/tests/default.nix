{ module_system }:
let
  inherit (module_system) cardinality;
  description = value: { inherit (value) name entry_name; };
in
[
  {
    name = "a cardinality is required, optional or multiple with the noun of an entry";
    outcome = map description [
      cardinality.required
      cardinality.optional
      (cardinality.multiple "browser")
    ];
    expectation = [
      {
        name = "required";
        entry_name = null;
      }
      {
        name = "optional";
        entry_name = null;
      }
      {
        name = "multiple";
        entry_name = "browser";
      }
    ];
  }
]
