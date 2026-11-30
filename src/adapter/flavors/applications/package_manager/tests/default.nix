{ core, platform }:
let
  package_manager = import ../. { inherit core platform; };
  inherit (platform.structures.applications) application;
  marker_name = marker: marker.name;
in
[
  {
    name = "the package manager of a person is an option of the flavor";
    outcome = package_manager.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the package manager of a person needs an activation";
    outcome = package_manager.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the package manager of a person is a role of an account";
    outcome = map marker_name package_manager.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a person has one package manager and no entries";
    outcome = package_manager.entry;
    expectation = null;
  }
  {
    name = "the package manager offers the interface of an application";
    outcome = package_manager.interface == application;
    expectation = true;
  }
]
