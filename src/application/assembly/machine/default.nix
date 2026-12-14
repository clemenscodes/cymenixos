{ core }:
{
  tree,
  configuration,
  channel_structures ? { },
}:
let
  inherit (core) module_system;
  assembly = import ../. { inherit module_system; };
  inherit (core.authority) machine_roots account_roots;
  tree_errors = tree.errors ++ (core.composition tree).errors;
  machine = assembly {
    inherit tree configuration channel_structures;
    keys = machine_roots ++ account_roots;
  };
in
if tree_errors != [ ] then { errors = tree_errors; } else machine
