{ cymenixos }:
let
  inherit (cymenixos) filling type;
  remote_storage = import ../. { inherit cymenixos; };
  storage = {
    name = "gdrive";
    service = "google_drive";
  };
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
  {
    name = "a remote storage has no mount, no synchronization and no encryption by default";
    outcome =
      let
        settings = filling {
          type = remote_storage.settings;
          value = storage;
        };
      in
      {
        inherit (settings) mount synchronization encryption;
      };
    expectation = {
      mount = null;
      synchronization = null;
      encryption = null;
    };
  }
  {
    name = "a declared encryption keeps the defaults of rclone for its names";
    outcome =
      (filling {
        type = remote_storage.settings;
        value = storage // {
          encryption = { };
        };
      }).encryption;
    expectation = {
      file_names = "standard";
      directory_names = "presence";
    };
  }
  {
    name = "a synchronization states its location, its interval and its direction";
    outcome = settings_errors (
      storage
      // {
        synchronization = {
          location = ".local/share/sync/gdrive";
          interval.milliseconds = 600000;
          direction = "download";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "a synchronization without its interval misses a field";
    outcome = settings_errors (
      storage
      // {
        synchronization = {
          location = ".local/share/sync/gdrive";
          direction = "download";
        };
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the direction of a synchronization is a direction the port knows";
    outcome = settings_errors (
      storage
      // {
        synchronization = {
          location = ".local/share/sync/gdrive";
          interval.milliseconds = 600000;
          direction = "sideways";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a mount states its location";
    outcome = settings_errors (storage // { mount.alias = "gdrives"; });
    expectation = [ "field_absence" ];
  }
]
