_:
let
  offer_values = import ../.;
  offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
in
[
  {
    name = "the values of the offers retain the order of the offers";
    outcome = offer_values [
      (offer "first")
      (offer "second")
    ];
    expectation = [
      "first"
      "second"
    ];
  }
  {
    name = "no offer yields no value";
    outcome = offer_values [ ];
    expectation = [ ];
  }
]
