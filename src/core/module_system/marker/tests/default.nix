{ module_system }:
let
  inherit (module_system) marker;
  machine_marker = marker "authority.machine";
  account_marker = marker "authority.account";
in
[
  {
    name = "a marker states its kind and its name";
    outcome = machine_marker;
    expectation = {
      module_system_variant = "marker";
      name = "authority.machine";
    };
  }
  {
    name = "the name of a marker is its name";
    outcome = marker.name account_marker;
    expectation = "authority.account";
  }
  {
    name = "the names of the markers of a port follow their order";
    outcome = marker.names {
      markers = [
        machine_marker
        account_marker
      ];
    };
    expectation = [
      "authority.machine"
      "authority.account"
    ];
  }
]
