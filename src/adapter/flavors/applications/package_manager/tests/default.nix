{ cymenixos }:
let
  inherit (cymenixos) filling;
  package_manager = import ../. { inherit cymenixos; };
  interface = cymenixos.linux.structures.applications.tool_interface;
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
    name = "every package manager of a person is one of a list of adapters";
    outcome = package_manager.adapters.name;
    expectation = "list";
  }
  {
    name = "the package managers name no default package manager by default";
    outcome =
      (filling {
        type = package_manager.settings;
        value = { };
      }).default_package_manager;
    expectation = null;
  }
  {
    name = "the package manager offers the interface of an application";
    outcome = package_manager.interface == interface;
    expectation = true;
  }
]
