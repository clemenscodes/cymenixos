let
  error = import ./error;
  cost = import ./cost;
  type = import ./type {inherit error;};
  structure = import ./structure {inherit error cost;};
  port = import ./port {inherit structure;};
  adapter = import ./adapter {inherit error structure;};
  contribution = import ./contribution;
in {
  inherit error cost type structure port adapter contribution;
}
