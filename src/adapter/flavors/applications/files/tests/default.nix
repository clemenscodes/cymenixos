{ cymenixos, platform }:
let
  fixture = import ../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance shell_work;
  secret_file = name: "/run/secrets/rclone/${name}";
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
        adapters.rclone.secret_files = {
          client = {
            identifier = secret_file "identifier";
            secret = secret_file "secret";
          };
          token = secret_file "token";
          encryption = {
            password = secret_file "password";
            salt = secret_file "salt";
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
    name = "the aliases of the drive open it in the default manager of the person";
    outcome = (shell_work storage.contributions).aliases;
    expectation = {
      gdrives = "y $GDRIVE_STORAGE";
      gdrivesync = "y $GDRIVE_SYNC";
    };
  }
]
