{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    coreutils
    gcr_3
    gcr_4
    gnome-keyring
    writeShellApplication
    ;
  inherit (cymenixos)
    adapter
    capability_wrapper
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages.lib) concatStrings mapAttrsToList optional;
  inherit (builtins) concatMap mapAttrs;
  unlocking_name = "gnome_keyring/login_password";
  path_case = account: path: "  ${account}) password_file=\"${path}\" ;;\n";
  unlocking_program =
    paths:
    writeShellApplication {
      name = "gnome_keyring_unlocking";
      runtimeInputs = [ coreutils ];
      text = ''
        account="$(id --user --name)"
        password_file=""
        case "$account" in
        ${concatStrings (mapAttrsToList path_case paths)}esac
        if [ -z "$password_file" ] || [ ! -r "$password_file" ]; then
          exec sleep infinity
        fi
        exec /usr/bin/gnome-keyring-daemon --foreground --replace --unlock \
          --components=secrets < "$password_file"
      '';
    };
  unlocking_service = paths: {
    name = "gnome_keyring_unlocking";
    invocation =
      process.invocation "${unlocking_program paths}/bin/gnome_keyring_unlocking"
        [ ];
  };
  module_arguments = {
    authentication = [ ];
    credential_change = [ "use_authtok" ];
    session = [ "auto_start" ];
  };
  keyring_phases = [
    "authentication"
    "credential_change"
    "session"
  ];
  ssh_agent_program = writeShellApplication {
    name = "gcr_ssh_agent";
    runtimeInputs = [ coreutils ];
    text = ''
      agent_directory="$XDG_RUNTIME_DIR/gcr"
      if [ ! -d "$agent_directory" ]; then
        mkdir --mode=0700 "$agent_directory"
      fi
      export SSH_AUTH_SOCK="$agent_directory/ssh"
      exec ${gcr_4}/libexec/gcr-ssh-agent --base-dir "$agent_directory"
    '';
  };
  agent_invocation =
    process.invocation "${ssh_agent_program}/bin/gcr_ssh_agent"
      [ ];
  agent_service = {
    name = "gcr_ssh_agent";
    invocation = agent_invocation;
  };
  daemon_wrapper = capability_wrapper {
    name = "gnome-keyring-daemon";
    program = "${gnome-keyring}/bin/gnome-keyring-daemon";
  };
in
adapter {
  port = ports.flavors.security.keyring;
  name = "gnome_keyring";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "authentication"
    "account_services"
    "keyring"
    "root"
    "secrets"
  ];
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  required_realizations = [
    "authentication"
    "root"
  ];
  settings = structure "gnome_keyring" {
    ssh_agent = structure.field type.boolean { default = true; };
    passwords = structure.field (type.map cymenixos.secrets.structures.secret) {
      default = { };
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      unlocking_reading =
        account: source:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "adapters"
            "gnome_keyring"
            "passwords"
            account
          ];
          name = unlocking_name;
          owner = account;
          inherit source;
        };
      unlocking_readings = mapAttrs unlocking_reading settings.passwords;
      unlocking_paths = mapAttrs (_: reading: reading.path) unlocking_readings;
      reading_list = mapAttrsToList (_: reading: reading) unlocking_readings;
      secret_errors = concatMap (reading: reading.errors) reading_list;
      agent_presence = settings.ssh_agent;
      agent_services = optional agent_presence agent_service;
      unlocking_presence = settings.passwords != { };
      unlocking_services = optional unlocking_presence (
        unlocking_service unlocking_paths
      );
      keyring_participant = phase: {
        kind = "keyring";
        modules.pam = {
          path = "${gnome-keyring}/lib/security/pam_gnome_keyring.so";
          arguments = module_arguments.${phase};
        };
        inherit phase;
        inherit (node) purposes;
      };
    in
    {
      errors = secret_errors;
      interface.realization = {
        keyring.protocol = "secret_service";
        secrets = [
          {
            secrets = map (reading: reading.offer) reading_list;
          }
        ];
        authentication = [
          {
            participants = map keyring_participant keyring_phases;
          }
        ];
        account_services = [
          {
            services.login = agent_services;
            services.graphical_session = unlocking_services;
          }
        ];
        root = [
          {
            programs = [
              gnome-keyring
              gcr_3
              gcr_4
            ];
            privileged_programs = [
              {
                path = "/usr/bin/gnome-keyring-daemon";
                source = "${daemon_wrapper}";
                mode = "0755";
                capabilities = "cap_ipc_lock+ep";
              }
            ];
          }
        ];
      };
    };
}
