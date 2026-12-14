{ cymenixos, module_system, ... }:
let
  inherit (builtins) all elem length;
  inherit (cymenixos.authority) machine_roots account_roots;
  adapter_source = ../../../../../adapter;
  walked_tree =
    sources:
    module_system.tree.walk {
      inherit sources;
      roots = machine_roots ++ account_roots;
      arguments = { inherit cymenixos; };
    };
  doubled_errors =
    (walked_tree [
      adapter_source
      adapter_source
    ]).errors;
  collision_variant = "declaration_collision";
  collision_presence = walk_error: walk_error.variant == collision_variant;
  userland_directory = [
    "flavors"
    "base"
    "userland"
  ];
  directory = walk_error: walk_error.directory;
in
[
  {
    name = "the walk of the tree of CymenixOS yields no error";
    outcome = (walked_tree [ adapter_source ]).errors;
    expectation = [ ];
  }
  {
    name = "a directory that two sources declare is a declaration collision";
    outcome = {
      collisions = length doubled_errors > 0;
      variants = all collision_presence doubled_errors;
      userland = elem userland_directory (map directory doubled_errors);
    };
    expectation = {
      collisions = true;
      variants = true;
      userland = true;
    };
  }
]
