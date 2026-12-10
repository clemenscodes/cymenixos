let
  cardinality_value = name: entry_name: {
    variant = "cardinality";
    inherit name entry_name;
  };
in
{
  required = cardinality_value "required" null;
  optional = cardinality_value "optional" null;
  list = cardinality_value "list" null;
  multiple = entry_name: cardinality_value "multiple" entry_name;
}
