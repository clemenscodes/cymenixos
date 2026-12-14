{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.files) removable_storage;
  marker_name = marker: marker.name;
  dependency_port = dependency: dependency.element.port.key;
in
[
  {
    name = "the removable storage of an account is an option of a flavor";
    outcome = removable_storage.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the adapter of the removable storage needs an activation";
    outcome = removable_storage.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the removable storage is a role of an account";
    outcome = map marker_name removable_storage.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the removable storage reads the notifications, the panels and the terminals";
    outcome = {
      notifications = dependency_port removable_storage.dependencies.notifications;
      panels = dependency_port removable_storage.dependencies.panels;
      terminals = dependency_port removable_storage.dependencies.terminals;
    };
    expectation = {
      notifications = "flavors.(flavor).session.desktop.notifications";
      panels = "flavors.(flavor).session.desktop.panel";
      terminals = "flavors.(flavor).applications.terminal";
    };
  }
]
