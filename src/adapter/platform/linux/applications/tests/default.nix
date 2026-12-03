_:
let
  inherit (builtins) mapAttrs typeOf;
  applications = import ../.;
  part_type = _: typeOf;
in
[
  {
    name = "the applications share three parts, each a function of the packages";
    outcome = mapAttrs part_type applications;
    expectation = {
      argument_package = "lambda";
      chromium_arguments = "lambda";
      default_variables = "lambda";
    };
  }
]
