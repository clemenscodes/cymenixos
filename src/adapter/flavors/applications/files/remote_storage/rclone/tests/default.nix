{ cymenixos, platform }:
let
  inherit (cymenixos) contribution type;
  inherit (builtins)
    filter
    head
    match
    readFile
    removeAttrs
    storeDir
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
  key = "files.remote_storage";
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
    adapter = "rclone";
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
  moved_storage = storage_instance (storage "/run/secrets/other");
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
  program_text =
    assembly: name:
    let
      programs = contribution.values [ "programs" ] assembly.contributions;
      name_presence = program: program.name == name;
      program = head (filter name_presence programs);
    in
    readFile "${program}/bin/${name}";
  configuration_program =
    assembly:
    head (
      match ".*(${storeDir}/[a-z0-9]+-configure-gdrive)/bin.*" (
        program_text assembly "mount-gdrive"
      )
    );
  configuration_text =
    assembly: readFile "${configuration_program assembly}/bin/configure-gdrive";
  token_files =
    assembly:
    match ".*token=\"[$][(]cat \"([^\"]*)\"[)]\".*" (configuration_text assembly);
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
      "fuse"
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
        program_text default_storage "mount-gdrive"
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
      match waiting (program_text default_storage "mount-gdrive") != null;
    expectation = true;
  }
  {
    name = "the configuration reads the token from its file while it runs";
    outcome = {
      default_storage = token_files default_storage;
      moved_storage = token_files moved_storage;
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
      match ".*${drive}.*${crypt}.*" (configuration_text default_storage) != null;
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
]
