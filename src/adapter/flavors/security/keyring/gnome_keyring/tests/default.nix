{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    length
    match
    ;
  inherit (cymenixos) type;
  gnome_keyring =
    cymenixos.tree.nodes."flavors/security/keyring".adapters.gnome_keyring;
  keyring =
    ssh_agent:
    gnome_keyring.implementation {
      node.services = [
        "login"
        "greetd"
      ];
      settings = { inherit ssh_agent; };
      contributions = [ ];
    };
  yielded = keyring "presence";
  login_services =
    stated_yield:
    let
      services_contribution = head (
        filter (receiving "flavors.(flavor).session.account_services") stated_yield.contributions
      );
    in
    map (service: service.name) services_contribution.value.services.login;
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for = key: (head (filter (receiving key) yielded.contributions)).value;
  stack = value_for "flavors.(flavor).security.authentication.stack";
  account_services = value_for "flavors.(flavor).session.account_services";
  hierarchy = value_for "flavors.(flavor).base.hierarchy";
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  participant_phase = participant: participant.phase;
  participant_kind = participant: {
    inherit (participant) kind kinds;
  };
  participant_services = participant: participant.services;
  daemon = head hierarchy.privileged_programs;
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
    expectation = "presence";
  }
  {
    name = "the keyring refuses an agent of ssh beside presence and absence";
    outcome = map (settings_error: settings_error.variant) (
      type.errors {
        type = gnome_keyring.settings;
        value.ssh_agent = "always";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a stated absence leaves ssh to the key agent of every account";
    outcome = login_services (keyring "absence");
    expectation = [ ];
  }
  {
    name = "the keyring contributes to the stack, the account services and the hierarchy";
    outcome = map receiver_key yielded.contributions;
    expectation = [
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).session.account_services"
      "flavors.(flavor).base.hierarchy"
    ];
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
    name = "the keyring takes part in the services of its node";
    outcome = map participant_services stack.participants;
    expectation = [
      [
        "login"
        "greetd"
      ]
      [
        "login"
        "greetd"
      ]
      [
        "login"
        "greetd"
      ]
    ];
  }
  {
    name = "every participant of the keyring is of the kind keyring";
    outcome = map participant_kind stack.participants;
    expectation = [
      {
        kind = "keyring";
        kinds.keyring = { };
      }
      {
        kind = "keyring";
        kinds.keyring = { };
      }
      {
        kind = "keyring";
        kinds.keyring = { };
      }
    ];
  }
  {
    name = "every participant of the keyring names pam_gnome_keyring of its package";
    outcome = map (participant: store_name participant.module) stack.participants;
    expectation = [
      module_name
      module_name
      module_name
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
    name = "the keyring of gnome serves the secret service";
    outcome = yielded.interface;
    expectation.protocol = "secret_service";
  }
  {
    name = "the keyring hands the hierarchy the keyring and two versions of gcr";
    outcome = length hierarchy.programs;
    expectation = 3;
  }
]
