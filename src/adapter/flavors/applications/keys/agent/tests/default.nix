{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  ports = cymenixos.tree.ports;
  agent = import ../. { inherit cymenixos; };
  variants =
    structure_type: value:
    let
      stated_errors = type.errors {
        type = structure_type;
        inherit value;
      };
      variant = stated_error: stated_error.variant;
    in
    map variant stated_errors;
  settings_errors = variants agent.settings;
  interface_errors = variants agent.interface;
  marker_name = marker: marker.name;
  key = {
    file = "/home/alice/keys/alice.asc";
    fingerprint = "ABCD1234";
  };
in
[
  {
    name = "the agent of the keys belongs to an account";
    outcome = map marker_name agent.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the agent of the keys costs an activation";
    outcome = agent.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the agent of the keys";
    outcome = agent.presence;
    expectation = presence.option;
  }
  {
    name = "the agent of the keys has no entry";
    outcome = agent.entry;
    expectation = null;
  }
  {
    name = "the agent of the keys trusts no key by default";
    outcome = agent.settings.fields.trusted_keys.default;
    expectation = [ ];
  }
  {
    name = "a trusted key states its file and its fingerprint";
    outcome = settings_errors { trusted_keys = [ key ]; };
    expectation = [ ];
  }
  {
    name = "a trusted key without its fingerprint misses a field";
    outcome = settings_errors { trusted_keys = [ { inherit (key) file; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a trusted key is a structure, never its fingerprint alone";
    outcome = settings_errors { trusted_keys = [ key.fingerprint ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the agent of the keys refuses a setting it does not declare";
    outcome = settings_errors { pinentry = "pinentry-curses"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the agent states its programs and its sockets";
    outcome = interface_errors {
      programs = {
        signature = "/usr/bin/gpg2";
        encryption = "/usr/bin/gpg";
      };
      sockets = {
        local = "gnupg/S.gpg-agent";
        forwarding_directory = "gnupg-remote";
      };
    };
    expectation = [ ];
  }
  {
    name = "the interface of the agent without its program for encryption misses a field";
    outcome = interface_errors {
      programs.signature = "/usr/bin/gpg2";
      sockets = {
        local = "gnupg/S.gpg-agent";
        forwarding_directory = "gnupg-remote";
      };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "the agent reads the smart card of the flavor where it has one";
    outcome =
      agent.dependencies.smart_card
      == type.option (type.adapter ports.flavors.security.tokens.smart_card);
    expectation = true;
  }
  {
    name = "the agent follows the smart card of the flavor and forwards from no origin by default";
    outcome = filling {
      type = agent.settings;
      value = { };
    };
    expectation = {
      trusted_keys = [ ];
      smart_card.presence = null;
      forwardings.origins = [ ];
    };
  }
  {
    name = "the agent declines the smart card by its absence";
    outcome = settings_errors { smart_card.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "the interface of the agent without its programs and its sockets misses both fields";
    outcome = interface_errors { };
    expectation = [
      "field_absence"
      "field_absence"
    ];
  }
  {
    name = "the agent reads the authentication agent of the flavor where it has one";
    outcome =
      agent.dependencies.authentication
      == type.option (type.adapter ports.flavors.session.desktop.authentication);
    expectation = true;
  }
]
