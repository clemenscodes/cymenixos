_:
let
  inherit (builtins) mapAttrs typeOf;
  applications = import ../.;
  part_type = _: typeOf;
in
[
  {
    name = "the applications share four parts, each a function";
    outcome = mapAttrs part_type applications;
    expectation = {
      argument_package = "lambda";
      chromium_arguments = "lambda";
      chromium_family = "lambda";
      default_variables = "lambda";
    };
  }
]
