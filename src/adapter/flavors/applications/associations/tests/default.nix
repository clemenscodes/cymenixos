{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) filling type;
  associations = platform.tree.ports.flavors.applications.associations;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = associations.settings;
        inherit value;
      }
    );
  settings = filling {
    type = associations.settings;
    value = { };
  };
  marker_name = marker: marker.name;
in
[
  {
    name = "the associations of a flavor are an option";
    outcome = associations.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the associations needs an activation";
    outcome = associations.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the associations belong to an account";
    outcome = map marker_name associations.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the associations decide no media type by default";
    outcome = settings.defaults;
    expectation = { };
  }
  {
    name = "a default names a role by its key";
    outcome = errors { defaults."text/plain" = "text.editors"; };
    expectation = [ ];
  }
  {
    name = "a default that names no role is a mismatch";
    outcome = errors { defaults."text/plain" = "notepad"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the associations read every role that offers an application";
    outcome = attrNames associations.dependencies;
    expectation = [
      "browsers"
      "browsers.(browser)"
      "chat.clients"
      "chat.clients.(client)"
      "development.version_control.clients"
      "development.version_control.clients.(client)"
      "documents.office"
      "documents.viewer"
      "files.manager"
      "images.editor"
      "images.viewer"
      "media.player"
      "package_manager"
      "terminal"
      "text.editors"
      "text.editors.(editor)"
      "text.viewer"
    ];
  }
]
