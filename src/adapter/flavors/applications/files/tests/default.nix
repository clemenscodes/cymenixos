{
  fixture,
}:
let
  inherit (fixture) instance;

  storage = instance {
    key = "files.remote_storage.adapters.rclone";
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files = {
      manager = {
        default_manager = "yazi";
        adapter = [ "yazi" ];
      };
      remote_storage = {
        adapter = [ "rclone" ];
        name = "gdrive";
        service = "google_drive";
        mount = {
          location = ".local/share/storage/gdrive";
          alias = "gdrives";
        };
        synchronization = {
          location = ".local/share/sync/gdrive";
          interval.milliseconds = 600000;
          direction = "download";
          alias = "gdrivesync";
        };
        adapters.rclone.secrets = {
          client = {
            identifier = fixture.secret;
            inherit (fixture) secret;
          };
          token = fixture.secret;
          encryption = {
            password = fixture.secret;
            salt = fixture.secret;
          };
        };
      };
    };
  };
in
[
  {
    name = "a machine with the manager and the remote storage assembles";
    outcome = storage.errors;
    expectation = [ ];
  }
  {
    name = "the aliases of the drive open it in the default manager of the account";
    outcome = storage.interface.aliases;
    expectation = {
      gdrives = "y $GDRIVE_STORAGE";
      gdrivesync = "y $GDRIVE_SYNC";
    };
  }
]
