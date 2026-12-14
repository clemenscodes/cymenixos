let
  error = import ./error;
  cost = import ./cost;
  cardinality = import ./cardinality;
  type = import ./type { inherit error table; };
  structure = import ./structure { inherit cost type; };
  record = import ./record { inherit filling type; };
  table = import ./table;
  marker = import ./marker;
  port = import ./port { inherit structure; };
  adapter = import ./adapter { inherit error structure; };
  recursion = import ./recursion;
  family = import ./family;
  selection = import ./selection;
  filling = import ./filling { inherit table type; };
  reference = import ./reference { inherit filling; };
  overlay = import ./overlay { inherit table type; };
  dependency = import ./dependency { inherit table type; };
  tree = import ./tree {
    inherit
      cardinality
      dependency
      error
      port
      table
      ;
  };
  configuration = import ./configuration {
    inherit
      error
      marker
      filling
      overlay
      table
      type
      ;
    inherit (tree)
      identifier
      node_keys
      key_text
      port_presence
      binding_presence
      ;
  };
in
{
  inherit
    error
    cost
    cardinality
    type
    structure
    record
    table
    dependency
    marker
    filling
    overlay
    port
    adapter
    recursion
    family
    selection
    tree
    configuration
    reference
    ;
}
