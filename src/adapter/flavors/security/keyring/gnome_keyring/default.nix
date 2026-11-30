{
  core,
  ports,
  packages,
  capability_wrapper,
  ...
}:
let
  inherit (packages)
    coreutils
    gcr_3
    gcr_4
    gnome-keyring
    writeShellApplication
    ;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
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
  daemon_wrapper = capability_wrapper {
    name = "gnome-keyring-daemon";
    program = "${gnome-keyring}/bin/gnome-keyring-daemon";
  };
in
adapter {
  port = ports.flavors.security.keyring;
  name = "gnome_keyring";
  receivers = [
    ports.flavors.security.authentication.stack
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, ... }:
    let
      keyring_participant = phase: {
        kind = "keyring";
        kinds.keyring = { };
        inherit phase;
        inherit (node) services;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          participants = map keyring_participant keyring_phases;
        })
        (contribution ports.flavors.session.account_services {
          services.login = [
            {
              name = "gcr_ssh_agent";
              invocation = agent_invocation;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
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
        })
      ];
    };
}
