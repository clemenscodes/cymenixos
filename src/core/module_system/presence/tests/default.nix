{ module_system }:
let
  inherit (module_system) presence;
in
[
  {
    name = "a presence is a requirement or an option";
    outcome = map (value: value.name) [
      presence.requirement
      presence.option
    ];
    expectation = [
      "requirement"
      "option"
    ];
  }
]
