{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) attrNames lessThan sort;
  inherit (cymenixos.tree.ports.flavors.applications) associations;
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
  role_name = role: role.name;
  role_names = map role_name (
    cymenixos.applications.roles associations.dependencies
  );
in
[
  {
    name = "the associations of a flavor are an option";
    outcome = associations.adapters.name;
    expectation = "optional";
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
    outcome = sort lessThan role_names;
    expectation = [
      "browsers"
      "chat.clients"
      "development.version_control.clients"
      "documents.office"
      "documents.viewer"
      "files.manager"
      "files.sharing"
      "games.launchers"
      "images.editor"
      "images.viewer"
      "mail.clients"
      "media.player"
      "package_manager"
      "terminal"
      "text.editors"
      "text.viewer"
    ];
  }
  {
    name = "the dependencies nest by the key of every role";
    outcome = attrNames associations.dependencies.text;
    expectation = [
      "editors"
      "viewer"
    ];
  }
  {
    name = "a role reads every adapter its port selects as a map";
    outcome = associations.dependencies.browsers.variant;
    expectation = "map";
  }
]
