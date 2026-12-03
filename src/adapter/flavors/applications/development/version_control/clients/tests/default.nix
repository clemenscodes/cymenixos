{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.development) version_control;
  clients =
    cymenixos.tree.ports.flavors.applications.development.version_control.clients;
  version_control_dependency = clients.dependencies.version_control;
  marker_name = marker: marker.name;
  structure_errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  collection_settings = filling {
    type = clients.collection;
    value = { };
  };
  interface = filling {
    type = clients.interface;
    value.application.command = "lazygit";
  };
in
[
  {
    name = "the clients of the version control are an option";
    outcome = clients.presence.name;
    expectation = "option";
  }
  {
    name = "a change of a client needs an activation";
    outcome = clients.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the clients belong to a person";
    outcome = map marker_name clients.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an entry of the clients is a client";
    outcome = clients.entry;
    expectation = "client";
  }
  {
    name = "a client depends on exactly one version control";
    outcome = version_control_dependency.variant;
    expectation = "adapter";
  }
  {
    name = "the version control a client depends on is the one above it";
    outcome = version_control_dependency.port == version_control;
    expectation = true;
  }
  {
    name = "the clients name no default client by default";
    outcome = collection_settings.default_client;
    expectation = null;
  }
  {
    name = "the default client is the name of an entry, never a number";
    outcome = structure_errors clients.collection { default_client = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a client is an application with its command alone by default";
    outcome = interface;
    expectation.application = {
      command = "lazygit";
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "a client without its command misses a field";
    outcome = structure_errors clients.interface { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a client has no setting of its port";
    outcome = structure_errors clients.settings { alias = "g"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the exception of the appearance states no color by default";
    outcome =
      (filling {
        type = clients.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a color of the exception of the appearance is a text, never a number";
    outcome = structure_errors clients.settings {
      appearance.theme.palette.accent = 1;
    };
    expectation = [ "type_mismatch" ];
  }
]
