{
  core,
  platform,
}:
let
  inherit (builtins)
    filter
    head
    length
    match
    ;
  inherit (core.module_system) type;
  gnome_keyring =
    platform.tree.nodes."flavors/security/keyring".adapters.gnome_keyring;
  yielded = gnome_keyring.implementation {
    node.services = [
      "login"
      "greetd"
    ];
    settings = { };
    contributions = [ ];
  };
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
in
[
  {
    name = "the keyring of gnome declares no settings of its own";
    outcome = gnome_keyring.settings.fields;
    expectation = { };
  }
  {
    name = "an empty value conforms to the settings of the keyring of gnome";
    outcome = type.errors {
      type = gnome_keyring.settings;
      value = { };
    };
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
    name = "no participant of the keyring names a module of the stack";
    outcome = map (participant: participant ? module) stack.participants;
    expectation = [
      false
      false
      false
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
    name = "the keyring hands the hierarchy the keyring and two versions of gcr";
    outcome = length hierarchy.programs;
    expectation = 3;
  }
]
