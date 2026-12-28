{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    filter
    head
    match
    removeAttrs
    ;
  inherit (fixture)
    entry_paths
    instance
    program_names
    session_variables
    ;
  adapter =
    let
      node = cymenixos.tree.nodes."flavors/applications/files/remote_storage";
    in
    node.adapters.rclone;
  port_node = cymenixos.tree.nodes."flavors/applications/files/remote_storage";
  application_program =
    arguments:
    cymenixos.packages.writeShellApplication arguments
    // {
      inherit (arguments) runtimeInputs;
    };
  input_packages = cymenixos.packages // {
    writeShellApplication = application_program;
  };
  input_adapter = import ../. {
    cymenixos = cymenixos // {
      packages = input_packages;
    };
  };
  key = "files.remote_storage.adapters.rclone";
  secrets = {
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
  offered_secret = secret_name: source: {
    name = "rclone/gdrive/${secret_name}";
    source = "${source}";
    owner = "alice";
  };
  storage_settings = {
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
    encryption = { };
  };
  bare_settings = {
    name = "gdrive";
    service = "google_drive";
  };
  remote_storage = token: {
    adapter = [ "rclone" ];
    adapters.rclone.secrets = secrets // {
      inherit token;
    };
  };
  storage = token: {
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files.remote_storage = remote_storage token // storage_settings;
  };
  storage_instance =
    stated_machine: instance (stated_machine // { inherit key; });
  default_storage = storage_instance (storage secrets.token);
  bare_storage = storage_instance {
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files.remote_storage =
      remote_storage secrets.token // bare_settings;
  };
  without_file_systems = storage_instance {
    applications.files.remote_storage =
      remote_storage secrets.token // storage_settings;
  };
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  service_name = service: service.name;
  variable_name = variable: variable.name;
  variable_value = variable: variable.value;
  input_node =
    node_value:
    filling {
      type = port_node.port.settings;
      value = node_value;
    };
  input_settings =
    settings_value:
    filling {
      type = adapter.settings;
      value = settings_value;
    };
  input_outcome =
    {
      node_value ? storage_settings,
      settings_value ? { inherit secrets; },
    }:
    input_adapter.implementation {
      node = input_node node_value;
      settings = input_settings settings_value;
      dependencies = {
        file_systems.commands.unmounting = "fixture-unmount";
        managers = { };
        secrets = fixture.secret_publications;
      };
      entries.user = "alice";
    };
  input_homes = arguments: (input_outcome arguments).interface.realization.home;
  default_programs = input_homes { };
  named_program =
    name: programs:
    let
      name_presence = program: program.name == name;
    in
    head (filter name_presence programs);
  program_text =
    homes: name:
    (named_program name (cymenixos.linux.field_values [ "programs" ] homes)).text;
  configuration_text = homes: program_text homes "configure-gdrive";
  token_paths =
    homes:
    match ".*token=\"[$][(]cat \"([^\"]*)\"[)]\".*" (configuration_text homes);
  text_match = pattern: text: match ".*${pattern}.*" text != null;
  synchronization_text =
    arguments: program_text (input_homes arguments) "sync-gdrive";
  mount_text = arguments: program_text (input_homes arguments) "mount-gdrive";
  file_systems_error =
    user:
    "preferences.${user}.flavors.console.applications.${key}: dependency "
    + "file_systems needs a node of port "
    + "flavors.(flavor).base.userspace_file_systems with an adapter";
in
[
  {
    name = "a machine with the remote storage of rclone assembles";
    outcome = default_storage.errors;
    expectation = [ ];
  }
  {
    name = "rclone needs the userspace file systems of its flavor";
    outcome = map cymenixos.error.description without_file_systems.errors;
    expectation = map file_systems_error [
      "alice"
      "bob"
    ];
  }
  {
    name = "rclone installs its programs for a mount and a synchronization";
    outcome = program_names default_storage.realization.home;
    expectation = [
      "rclone"
      "configure-gdrive"
      "mount-gdrive"
      "unmount-gdrive"
      "sync-gdrive"
    ];
  }
  {
    name = "a storage without a mount or a synchronization only configures rclone";
    outcome = {
      programs = program_names bare_storage.realization.home;
      services = cymenixos.linux.field_values [
        "session"
        "services"
        "login"
      ] bare_storage.realization.home;
      variables = session_variables bare_storage.realization.home;
      persistence = cymenixos.linux.field_values [
        "persistence"
        "directories"
      ] bare_storage.realization.home;
    };
    expectation = {
      programs = [
        "rclone"
        "configure-gdrive"
      ];
      services = [ ];
      variables = [ ];
      persistence = [ ];
    };
  }
  {
    name = "a declared browser installs Rclone Browser";
    outcome = map (program: program.pname or program.name) (
      cymenixos.linux.field_values [ "programs" ] (input_homes {
        settings_value = {
          inherit secrets;
          browser = true;
        };
      })
    );
    expectation = [
      "rclone"
      "configure-gdrive"
      "rclone-browser"
      "mount-gdrive"
      "unmount-gdrive"
      "sync-gdrive"
    ];
  }
  {
    name = "rclone mounts and copies the drive while alice is logged in";
    outcome = map service_name (
      cymenixos.linux.field_values [
        "session"
        "services"
        "login"
      ] default_storage.realization.home
    );
    expectation = [
      "rclone_gdrive"
      "rclone_gdrive_synchronization"
    ];
  }
  {
    name = "rclone names its directories in variables of the session";
    outcome = map variable_name (
      session_variables default_storage.realization.home
    );
    expectation = [
      "GDRIVE_STORAGE"
      "GDRIVE_SYNC"
    ];
  }
  {
    name = "the copy of the drive persists across starts";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] default_storage.realization.home;
    expectation = [ ".local/share/sync/gdrive" ];
  }
  {
    name = "rclone writes no file of the home, so no secret reaches the store";
    outcome = entry_paths "files" default_storage.realization.home;
    expectation = [ ];
  }
  {
    name = "an account without a manager of files has no aliases of the drive";
    outcome = default_storage.interface.aliases;
    expectation = { };
  }
  {
    name = "the mount of the storage mounts the files remote of the storage";
    outcome = text_match "mount gdrive_files: \"[$]storage\"" (
      program_text default_programs "mount-gdrive"
    );
    expectation = true;
  }
  {
    name =
      "the mount waits until the storage responds, asking every 30 seconds,"
      + " so a start without the network never ends the service";
    outcome =
      let
        waiting =
          "until rclone --config \"[^\"]*\" about gdrive:; do\n"
          + "[^\n]*\n *sleep 30\ndone\n"
          + "exec rclone --config [^\n]*\n *mount gdrive_files: ";
      in
      text_match waiting (program_text default_programs "mount-gdrive");
    expectation = true;
  }
  {
    name = "the mount retains the defaults of rclone for its cache and polling";
    outcome =
      let
        text = mount_text { };
      in
      {
        mode = text_match "--vfs-cache-mode off" text;
        size = text_match "--vfs-cache-max-size" text;
        polling = text_match "--poll-interval 60000ms" text;
        directory = text_match "--cache-dir" text;
      };
    expectation = {
      mode = true;
      size = false;
      polling = true;
      directory = false;
    };
  }
  {
    name = "a declared cache and polling reach the mount";
    outcome =
      let
        text = mount_text {
          settings_value = {
            inherit secrets;
            cache = {
              mode = "full";
              size = "256M";
              directory = "runtime";
            };
            polling.interval.milliseconds = 600000;
          };
        };
      in
      {
        mode = text_match "--vfs-cache-mode full" text;
        size = text_match "--vfs-cache-max-size 256M" text;
        polling = text_match "--poll-interval 600000ms" text;
        directory = text_match "--cache-dir \"[$]XDG_RUNTIME_DIR\"" text;
      };
    expectation = {
      mode = true;
      size = true;
      polling = true;
      directory = true;
    };
  }
  {
    name = "the synchronization retains the defaults of rclone for its transfers";
    outcome =
      let
        text = synchronization_text { };
      in
      {
        transfers = text_match "--transfers=4" text;
        bandwidth = text_match "--bwlimit" text;
        checks = text_match "--check-first" text;
      };
    expectation = {
      transfers = true;
      bandwidth = false;
      checks = false;
    };
  }
  {
    name = "a declared synchronization of rclone reaches its program";
    outcome =
      let
        text = synchronization_text {
          settings_value = {
            inherit secrets;
            synchronization = {
              transfers = 8;
              bandwidth = "8.5M";
              checks = "precedence";
            };
          };
        };
      in
      {
        transfers = text_match "--transfers=8" text;
        bandwidth = text_match "--bwlimit=8.5M" text;
        checks = text_match "--check-first" text;
      };
    expectation = {
      transfers = true;
      bandwidth = true;
      checks = true;
    };
  }
  {
    name = "the synchronization downloads the storage in its declared interval";
    outcome =
      let
        text = synchronization_text { };
      in
      {
        direction = text_match "sync gdrive_files: \"[$]synchronization\"" text;
        interval = text_match "\n *sleep 600\n" text;
      };
    expectation = {
      direction = true;
      interval = true;
    };
  }
  {
    name = "an upload copies the local directory onto the storage";
    outcome =
      text_match "sync \"[$]synchronization\" gdrive_files:"
        (synchronization_text {
          node_value = storage_settings // {
            synchronization = storage_settings.synchronization // {
              direction = "upload";
              interval.milliseconds = 1500;
            };
          };
        });
    expectation = true;
  }
  {
    name = "an interval below a second sleeps its fraction";
    outcome = text_match "\n *sleep 1.500\n" (synchronization_text {
      node_value = storage_settings // {
        synchronization = storage_settings.synchronization // {
          interval.milliseconds = 1500;
        };
      };
    });
    expectation = true;
  }
  {
    name = "the configuration reads the token from its secret while it runs";
    outcome = token_paths default_programs;
    expectation = [ "${fixture.published_secret "alice" "rclone/gdrive/token"}" ];
  }
  {
    name =
      "rclone offers every secret of the storage and its encryption as a secret of the account"
      + " ";
    outcome = cymenixos.linux.field_values [ "secrets" ] default_programs;
    expectation = [
      (offered_secret "client_identifier" secrets.client.identifier)
      (offered_secret "client_secret" secrets.client.secret)
      (offered_secret "token" secrets.token)
      (offered_secret "encryption_password" secrets.encryption.password)
      (offered_secret "encryption_salt" secrets.encryption.salt)
    ];
  }
  {
    name = "the storage of google_drive is a drive encrypted by its crypt";
    outcome =
      let
        drive = "[[]gdrive[]]\ntype = drive\n";
        crypt =
          "[[]gdrive_crypt[]]\ntype = crypt\nremote = gdrive:\n"
          + "filename_encryption = standard\n"
          + "directory_name_encryption = true\n";
        files = "[[]gdrive_files[]]\ntype = alias\nremote = gdrive_crypt:\n";
      in
      text_match "${drive}.*${crypt}.*${files}" (configuration_text default_programs);
    expectation = true;
  }
  {
    name = "a declared encryption of the names reaches the crypt";
    outcome =
      text_match
        "filename_encryption = obfuscate\ndirectory_name_encryption = false\n"
        (
          configuration_text (input_homes {
            node_value = storage_settings // {
              encryption = {
                file_names = "obfuscation";
                directory_names = false;
              };
            };
          })
        );
    expectation = true;
  }
  {
    name = "a storage without encryption reaches the drive itself";
    outcome =
      let
        text = configuration_text (input_homes {
          node_value = removeAttrs storage_settings [ "encryption" ];
        });
      in
      {
        crypt = text_match "gdrive_crypt" text;
        files = text_match "[[]gdrive_files[]]\ntype = alias\nremote = gdrive:\n" text;
        salt = text_match "encryption_salt" text;
      };
    expectation = {
      crypt = false;
      files = true;
      salt = false;
    };
  }
  {
    name = "an encrypted storage without the secrets of its encryption is an error";
    outcome =
      map (outcome_error: outcome_error.variant)
        (input_outcome {
          settings_value.secrets = removeAttrs secrets [ "encryption" ];
        }).errors;
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone conforms with its secrets";
    outcome = settings_errors { inherit secrets; };
    expectation = [ ];
  }
  {
    name = "rclone without its secrets misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone without the token among its secrets misses a field";
    outcome = settings_errors {
      secrets = removeAttrs secrets [ "token" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone without the salt of its encryption misses a field";
    outcome = settings_errors {
      secrets = secrets // {
        encryption = removeAttrs secrets.encryption [ "salt" ];
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the variables of the drive name it below the home of alice";
    outcome = map variable_value (
      session_variables default_storage.realization.home
    );
    expectation = [
      "/home/alice/.local/share/storage/gdrive"
      "/home/alice/.local/share/sync/gdrive"
    ];
  }
  {
    name = "the mount and the unmount unmount through the command of the file systems";
    outcome = {
      unmount = text_match "if ! fixture-unmount \"[$]storage\"; then" (
        program_text default_programs "unmount-gdrive"
      );
      mount = text_match "\n *fixture-unmount --lazy \"[$]storage\"\n" (
        program_text default_programs "mount-gdrive"
      );
      literal = text_match "fusermount3" (
        program_text default_programs "unmount-gdrive"
        + program_text default_programs "mount-gdrive"
      );
    };
    expectation = {
      unmount = true;
      mount = true;
      literal = false;
    };
  }
  {
    name = "the unmount kills what ignores its termination after 10s and gives up after 15s";
    outcome =
      let
        bound =
          "-ge 15 ]; then\n *echo \"error: unmount-gdrive: [^\n]*\n *exit 1\n.*"
          + "-eq 10 ]; then\n *if fuser --kill --mount \"[$]storage\"; then\n";
      in
      text_match bound (program_text default_programs "unmount-gdrive");
    expectation = true;
  }
]
