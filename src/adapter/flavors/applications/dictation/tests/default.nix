{ cymenixos }:
let
  dictation = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "the dictation of a person is an option";
    outcome = dictation.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the dictation needs an activation";
    outcome = dictation.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the dictation belongs to an account";
    outcome = map marker_name dictation.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the dictation has no entry";
    outcome = dictation.entry;
    expectation = null;
  }
]
