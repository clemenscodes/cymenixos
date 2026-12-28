{ cymenixos, fixture, ... }:
let
  inherit (builtins)
    attrNames
    head
    length
    match
    removeAttrs
    ;
  inherit (cymenixos) type;
  gnome_keyring =
    cymenixos.tree.nodes."flavors/security/keyring".adapters.gnome_keyring;
  purposes = [
    "console_login"
    "display_login"
  ];
  unlocked_keyring =
    ssh_agent: passwords:
    gnome_keyring.implementation {
      node = { inherit purposes; };
      settings = { inherit ssh_agent passwords; };
      dependencies.secrets = fixture.secret_publications;
    };
  keyring = ssh_agent: unlocked_keyring ssh_agent { };
  yielded = keyring true;
  unlocking_yield = unlocked_keyring true {
    alice = fixture.secret;
  };
  graphical_services =
    stated_yield:
    let
      services_realization = head stated_yield.interface.realization.account_services;
    in
    map (service: service.name) services_realization.services.graphical_session;
  login_services =
    stated_yield:
    let
      services_realization = head stated_yield.interface.realization.account_services;
    in
    map (service: service.name) services_realization.services.login;
  value_for = channel: head yielded.interface.realization.${channel};
  stack = value_for "authentication";
  account_services = value_for "account_services";
  root_work = value_for "root";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  participant_phase = participant: participant.phase;
  participant_kind = participant: participant.kind;
  participant_purposes = participant: participant.purposes;
  daemon = head root_work.privileged_programs;
  module_name = "${gnome_keyring_name}/lib/security/pam_gnome_keyring.so";
  gnome_keyring_name = store_name "${cymenixos.packages.gnome-keyring}";
in
[
  {
    name = "the keyring of gnome starts the agent of gcr for ssh by default";
    outcome =
      (cymenixos.filling {
        type = gnome_keyring.settings;
        value = { };
      }).ssh_agent;
    expectation = true;
  }
  {
    name = "the agent of ssh of the keyring is a boolean, never a text";
    outcome = map (settings_error: settings_error.variant) (
      type.errors {
        type = gnome_keyring.settings;
        value.ssh_agent = "always";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an agent of ssh turned off leaves ssh to the key agent of every account";
    outcome = login_services (keyring false);
    expectation = [ ];
  }
  {
    name = "the keyring offers its realization in five channels";
    outcome = attrNames yielded.interface.realization;
    expectation = [
      "account_services"
      "authentication"
      "keyring"
      "root"
      "secrets"
    ];
  }
  {
    name = "the keyring unlocks no keyring and offers no secret by default";
    outcome = {
      inherit
        (cymenixos.filling {
          type = gnome_keyring.settings;
          value = { };
        })
        passwords
        ;
      services = graphical_services yielded;
      inherit (head yielded.interface.realization.secrets) secrets;
    };
    expectation = {
      passwords = { };
      services = [ ];
      secrets = [ ];
    };
  }
  {
    name =
      "the login password of an account is its secret and unlocks the keyring in its graphical"
      + " session";
    outcome = {
      services = graphical_services unlocking_yield;
      inherit (head unlocking_yield.interface.realization.secrets) secrets;
    };
    expectation = {
      services = [ "gnome_keyring_unlocking" ];
      secrets = [
        {
          name = "gnome_keyring/login_password";
          source = fixture.secret;
          owner = "alice";
        }
      ];
    };
  }
  {
    name = "a login password that no adapter of the secrets claims is an error at its setting";
    outcome =
      map (stated_error: stated_error.path)
        (unlocked_keyring true { alice = fixture.unclaimed_secret; }).errors;
    expectation = [
      [
        "adapters"
        "gnome_keyring"
        "passwords"
        "alice"
      ]
    ];
  }
  {
    name = "the keyring offers Linux the Secret Service as its protocol, and its port nothing";
    outcome = {
      inherit (yielded.interface.realization) keyring;
      interface = removeAttrs yielded.interface [ "realization" ];
    };
    expectation = {
      keyring.protocol = "secret_service";
      interface = { };
    };
  }
  {
    name = "the keyring takes part in the three phases of the stack";
    outcome = map participant_phase stack.participants;
    expectation = [
      "authentication"
      "credential_change"
      "session"
    ];
  }
  {
    name = "the keyring takes part in the purposes of its node";
    outcome = map participant_purposes stack.participants;
    expectation = [
      purposes
      purposes
      purposes
    ];
  }
  {
    name = "every participant of the keyring is of the kind keyring";
    outcome = map participant_kind stack.participants;
    expectation = [
      "keyring"
      "keyring"
      "keyring"
    ];
  }
  {
    name = "every participant of the keyring offers pam_gnome_keyring of its package";
    outcome = map (
      participant: store_name participant.modules.pam.path
    ) stack.participants;
    expectation = [
      module_name
      module_name
      module_name
    ];
  }
  {
    name =
      "the module of the keyring takes the password, the new password "
      + "and starts its daemon with the session";
    outcome = map (
      participant: participant.modules.pam.arguments
    ) stack.participants;
    expectation = [
      [ ]
      [ "use_authtok" ]
      [ "auto_start" ]
    ];
  }
  {
    name = "the keyring starts the agent of gcr for ssh with the login of the account";
    outcome = map (service: service.name) account_services.services.login;
    expectation = [ "gcr_ssh_agent" ];
  }
  {
    name = "the daemon of the keyring is a wrapper with the capability to lock memory";
    outcome = {
      inherit (daemon) path mode capabilities;
      name = store_name daemon.source;
    };
    expectation = {
      path = "/usr/bin/gnome-keyring-daemon";
      mode = "0755";
      capabilities = "cap_ipc_lock+ep";
      name = "capability-wrapper-gnome-keyring-daemon";
    };
  }
  {
    name = "the keyring offers the root the keyring and two versions of gcr";
    outcome = length root_work.programs;
    expectation = 3;
  }
]
