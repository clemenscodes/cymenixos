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
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages.lib) optional;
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
  agent_presences = type.enumeration [
    "presence"
    "absence"
  ];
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
  settings = structure "gnome_keyring" {
    ssh_agent = structure.field agent_presences { default = "presence"; };
  };
  implementation =
    { node, settings, ... }:
    let
      agent_presence = settings.ssh_agent == "presence";
      agent_services = optional agent_presence agent_service;
      keyring_participant = phase: {
        kind = "keyring";
        kinds.keyring = { };
        module = "${gnome-keyring}/lib/security/pam_gnome_keyring.so";
        inherit phase;
        inherit (node) services;
      };
    in
    {
      interface.protocol = "secret_service";
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          participants = map keyring_participant keyring_phases;
        })
        (contribution ports.flavors.session.account_services {
          services.login = agent_services;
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
