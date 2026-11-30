{ platform, ... }:
let
  inherit (builtins) all elem length;
  doubled_platform = platform.extension [ ../../.. ];
  doubled_errors = doubled_platform.tree.errors;
  collision_variant = "declaration_collision";
  collision_presence = walk_error: walk_error.variant == collision_variant;
  hierarchy_directory = [
    "flavors"
    "base"
    "hierarchy"
  ];
  directory = walk_error: walk_error.directory;
in
[
  {
    name = "the walk of the tree of CymenixOS yields no error";
    outcome = platform.tree.errors;
    expectation = [ ];
  }
  {
    name = "a directory that two sources declare is a declaration collision";
    outcome = {
      collisions = length doubled_errors > 0;
      variants = all collision_presence doubled_errors;
      hierarchy = elem hierarchy_directory (map directory doubled_errors);
    };
    expectation = {
      collisions = true;
      variants = true;
      hierarchy = true;
    };
  }
]
