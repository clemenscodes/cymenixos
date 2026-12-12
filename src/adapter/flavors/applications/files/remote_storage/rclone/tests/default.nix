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
  remote_storage = token_file: {
    adapter = [ "rclone" ];
    name = "gdrive";
    service = "google_drive";
    adapters.rclone.secret_files = secret_files // {
      token = token_file;
    };
  };
  storage = token_file: {
    flavor.base.userspace_file_systems.adapter = "fuse";
    applications.files.remote_storage = remote_storage token_file;
  };
  storage_instance =
    stated_machine: instance (stated_machine // { inherit key; });
  default_storage = storage_instance (storage secret_files.token);
  without_file_systems = storage_instance {
    applications.files.remote_storage = remote_storage secret_files.token;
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
  input_node = filling {
    type = port_node.port.settings;
    value = {
      name = "gdrive";
      service = "google_drive";
    };
  };
  input_settings =
    token_file:
    filling {
      type = adapter.settings;
      value.secret_files = secret_files // {
        token = token_file;
      };
    };
  input_contributions =
    token_file:
    fixture.implementation_values (
      input_adapter.implementation {
        node = input_node;
        settings = input_settings token_file;
        dependencies = {
          file_systems = { };
          managers = { };
        };
        entries.user = "alice";
      }
    );
  default_programs = input_contributions secret_files.token;
  moved_programs = input_contributions "/run/secrets/other";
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
    contributions:
    (named_program "configure-gdrive"
      (named_program "mount-gdrive" (
        contribution.values [ "programs" ] contributions
      )).runtimeInputs
    ).text;
  token_files =
    contributions:
    match ".*token=\"[$][(]cat \"([^\"]*)\"[)]\".*" (
      configuration_text contributions
    );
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
    name = "rclone installs its programs";
    outcome = program_names default_storage.contributions;
    expectation = [
      "rclone"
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
    name = "the mount of the storage mounts its remote by the name of the storage";
    outcome =
      match ".*mount gdrive_mount: \"[$]storage\".*" (
        program_text default_programs "mount-gdrive"
      ) != null;
    expectation = true;
  }
  {
    name =
      "the mount waits until the storage responds, asking every 30 seconds,"
      + " so a start without the network never ends the service";
    outcome =
      let
        waiting =
          ".*until rclone --config \"[^\"]*\" about gdrive:; do\n"
          + "[^\n]*\n *sleep 30\ndone\n"
          + "exec rclone --config [^\n]*\n *mount gdrive_mount: .*";
      in
      match waiting (program_text default_programs "mount-gdrive") != null;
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
        crypt = "[[]gdrive_crypt[]]\ntype = crypt\nremote = gdrive:\n";
      in
      match ".*${drive}.*${crypt}.*" (configuration_text default_programs) != null;
    expectation = true;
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
    name = "the unmount kills what ignores its termination after 10s and gives up after 15s";
    outcome =
      let
        bound =
          ".*-ge 15 ]; then\n *echo \"error: unmount-gdrive: [^\n]*\n *exit 1\n.*"
          + "-eq 10 ]; then\n *if fuser --kill --mount \"[$]storage\"; then\n.*";
      in
      match bound (program_text default_programs "unmount-gdrive") != null;
    expectation = true;
  }
]
