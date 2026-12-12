{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    filter
    head
    match
    removeAttrs
    ;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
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
  secret_files = {
    client = {
      identifier = "/run/secrets/rclone/identifier";
      secret = "/run/secrets/rclone/secret";
    };
    token = "/run/secrets/rclone/token";
    encryption = {
      password = "/run/secrets/rclone/password";
      salt = "/run/secrets/rclone/salt";
    };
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
  remote_storage = token_file: {
    adapter = [ "rclone" ];
    adapters.rclone.secret_files = secret_files // {
      token = token_file;
    };
  };
  storage = token_file: {
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files.remote_storage =
      remote_storage token_file // storage_settings;
  };
  storage_instance =
    stated_machine: instance (stated_machine // { inherit key; });
  default_storage = storage_instance (storage secret_files.token);
  bare_storage = storage_instance {
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files.remote_storage =
      remote_storage secret_files.token // bare_settings;
  };
  without_file_systems = storage_instance {
    applications.files.remote_storage =
      remote_storage secret_files.token // storage_settings;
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
  receiver_path = record: record.receiver_path;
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
      settings_value ? { inherit secret_files; },
    }:
    input_adapter.implementation {
      node = input_node node_value;
      settings = input_settings settings_value;
      dependencies = {
        file_systems.commands.unmounting = "fixture-unmount";
        managers = { };
      };
      entries.user = "alice";
    };
  input_contributions =
    arguments: fixture.implementation_values (input_outcome arguments);
  default_programs = input_contributions { };
  moved_programs = input_contributions {
    settings_value.secret_files = secret_files // {
      token = "/run/secrets/other";
    };
  };
  named_program =
    name: programs:
    let
      name_presence = program: program.name == name;
    in
    head (filter name_presence programs);
  program_text =
    contributions: name:
    (named_program name (contribution.values [ "programs" ] contributions)).text;
  configuration_text =
    contributions: program_text contributions "configure-gdrive";
  token_files =
    contributions:
    match ".*token=\"[$][(]cat \"([^\"]*)\"[)]\".*" (
      configuration_text contributions
    );
  text_match = pattern: text: match ".*${pattern}.*" text != null;
  synchronization_text =
    arguments: program_text (input_contributions arguments) "sync-gdrive";
  mount_text =
    arguments: program_text (input_contributions arguments) "mount-gdrive";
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
    outcome = program_names default_storage.contributions;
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
      programs = program_names bare_storage.contributions;
      services = contribution.values [
        "session"
        "services"
        "login"
      ] bare_storage.contributions;
      variables = session_variables bare_storage.contributions;
      persistence = contribution.values [
        "persistence"
        "directories"
      ] bare_storage.contributions;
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
      contribution.values [ "programs" ] (input_contributions {
        settings_value = {
          inherit secret_files;
          browser = "presence";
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
      contribution.values [
        "session"
        "services"
        "login"
      ] default_storage.contributions
    );
    expectation = [
      "rclone_gdrive"
      "rclone_gdrive_synchronization"
    ];
  }
  {
    name = "rclone names its directories in variables of the session";
    outcome = map variable_name (session_variables default_storage.contributions);
    expectation = [
      "GDRIVE_STORAGE"
      "GDRIVE_SYNC"
    ];
  }
  {
    name = "the copy of the drive persists across starts";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] default_storage.contributions;
    expectation = [ ".local/share/sync/gdrive" ];
  }
  {
    name = "rclone writes no file of the home, so no secret reaches the store";
    outcome = entry_paths "files" default_storage.contributions;
    expectation = [ ];
  }
  {
    name = "a person without a manager of files has no aliases of the drive";
    outcome = map receiver_path default_storage.records;
    expectation = [ [ "preferences" ] ];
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
    name = "the mount keeps the defaults of rclone for its cache and polling";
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
            inherit secret_files;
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
    name = "the synchronization keeps the defaults of rclone for its transfers";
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
            inherit secret_files;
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
    name = "the configuration reads the token from its file while it runs";
    outcome = {
      default_storage = token_files default_programs;
      moved_storage = token_files moved_programs;
    };
    expectation = {
      default_storage = [ "/run/secrets/rclone/token" ];
      moved_storage = [ "/run/secrets/other" ];
    };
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
          configuration_text (input_contributions {
            node_value = storage_settings // {
              encryption = {
                file_names = "obfuscation";
                directory_names = "absence";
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
        text = configuration_text (input_contributions {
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
    name = "an encrypted storage without the files of its encryption is an error";
    outcome =
      map (outcome_error: outcome_error.variant)
        (input_outcome {
          settings_value.secret_files = removeAttrs secret_files [ "encryption" ];
        }).errors;
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone conforms with its secret files";
    outcome = settings_errors { inherit secret_files; };
    expectation = [ ];
  }
  {
    name = "rclone without its secret files misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone without the token among its secret files misses a field";
    outcome = settings_errors {
      secret_files = removeAttrs secret_files [ "token" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "rclone without the salt of its encryption misses a field";
    outcome = settings_errors {
      secret_files = secret_files // {
        encryption = removeAttrs secret_files.encryption [ "salt" ];
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the variables of the drive name it below the home of alice";
    outcome = map variable_value (session_variables default_storage.contributions);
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
