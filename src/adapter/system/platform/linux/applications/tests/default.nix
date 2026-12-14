_:
let
  inherit (builtins) mapAttrs typeOf;
  applications = import ../.;
  part_type = _: typeOf;
in
[
  {
    name = "the applications share two functions and the list of the web media types";
    outcome = mapAttrs part_type applications;
    expectation = {
      argument_package = "lambda";
      default_variables = "lambda";
      web_media_types = "list";
    };
  }
]
