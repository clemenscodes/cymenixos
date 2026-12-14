{ platform }:
let
  inherit (platform.cymenixos.linux) field_values;
in
[
  {
    name = "the values of a field join the lists at its path in the order of the values";
    outcome =
      field_values
        [ "session" "services" ]
        [
          { session.services = [ "first" ]; }
          { session = { }; }
          { }
          { session.services = [ "second" ]; }
        ];
    expectation = [
      "first"
      "second"
    ];
  }
]
