{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  flavors = import ../. { inherit cymenixos; };
  collection_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = flavors.collection;
        inherit value;
      }
    );
in
[
  {
    name = "a machine names its flavors as entries of any number";
    outcome = flavors.adapters.name;
    expectation = "multiple";
  }
  {
    name = "replacing a flavor costs a reboot";
    outcome = flavors.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the flavors belong to the machine";
    outcome = map (marker: marker.name) flavors.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the entries of the flavors are named flavor";
    outcome = flavors.entry;
    expectation = "flavor";
  }
  {
    name = "a default flavor that is text conforms";
    outcome = collection_errors { default_flavor = "console"; };
    expectation = [ ];
  }
  {
    name = "flavors without a default flavor miss a field";
    outcome = collection_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a default flavor that is a number is no entry name";
    outcome = collection_errors { default_flavor = 1; };
    expectation = [ "type_mismatch" ];
  }
]
