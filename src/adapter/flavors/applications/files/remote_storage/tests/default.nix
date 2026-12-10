{ cymenixos }:
let
  inherit (cymenixos) type;
  remote_storage = import ../. { inherit cymenixos; };
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = remote_storage.settings;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "the remote storage of a flavor is an option";
    outcome = remote_storage.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the remote storage needs an activation";
    outcome = remote_storage.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the remote storage belongs to an account";
    outcome = map marker_name remote_storage.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "every client of the remote storage is one of a list of adapters";
    outcome = remote_storage.adapters.name;
    expectation = "list";
  }
  {
    name = "a remote storage states its name and its service";
    outcome = settings_errors {
      name = "gdrive";
      service = "google_drive";
    };
    expectation = [ ];
  }
  {
    name = "a remote storage without its service misses a field";
    outcome = settings_errors { name = "gdrive"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the service of a remote storage is a service the port knows";
    outcome = settings_errors {
      name = "box";
      service = "dropbox";
    };
    expectation = [ "type_mismatch" ];
  }
]
