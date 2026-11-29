let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
in {
  inherit error cost type structure;
}
