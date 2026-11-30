{
  core,
  platform,
}:
let
  inherit (builtins)
    filter
    head
    match
    parseDrvName
    ;
  inherit (core.module_system) filling type;
  yubico =
    platform.tree.nodes."flavors/security/authentication/methods".adapters.yubico;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = yubico.settings;
        inherit value;
      }
    );
  filled = filling {
    type = yubico.settings;
    value = { };
  };
  yielded =
    settings:
    yubico.implementation {
      node = {
        services = [ "login" ];
        position = 2;
      };
      inherit settings;
      contributions = [ ];
    };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for =
    settings: key:
    (head (filter (receiving key) (yielded settings).contributions)).value;
  stack_key = "flavors.(flavor).security.authentication.stack";
  stack_work = settings: value_for settings stack_key;
  stack_factor = settings: head (stack_work settings).factors;
  client_factor = stack_factor {
    mode = "client";
    identifiers = [
      "1"
      "2"
    ];
  };
  response_factor = stack_factor {
    mode = "challenge_response";
    identifiers = [ "1" ];
  };
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  hierarchy = value_for filled "flavors.(flavor).base.hierarchy";
in
[
  {
    name = "a yubico method works as a client by default";
    outcome = filled.mode;
    expectation = "client";
  }
  {
    name = "a yubico method names no identifier by default";
    outcome = filled.identifiers;
    expectation = [ ];
  }
  {
    name = "a yubico method in the mode of a challenge response conforms";
    outcome = errors { mode = "challenge_response"; };
    expectation = [ ];
  }
  {
    name = "a yubico method refuses a mode beside its two modes";
    outcome = errors { mode = "otp"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "yubico contributes to the stack and the hierarchy";
    outcome = map receiver_key (yielded filled).contributions;
    expectation = [
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the factor of a client of yubico states its mode and its identifiers";
    outcome = {
      inherit (client_factor) kind kinds;
    };
    expectation = {
      kind = "yubico_otp";
      kinds.yubico_otp = {
        mode = "client";
        identifiers = [
          "1"
          "2"
        ];
      };
    };
  }
  {
    name = "the factor of a challenge response of yubico states its mode";
    outcome = response_factor.kinds.yubico_otp.mode;
    expectation = "challenge_response";
  }
  {
    name = "the factor of yubico takes the services and the position of its node";
    outcome = {
      inherit (client_factor) services position;
    };
    expectation = {
      services = [ "login" ];
      position = 2;
    };
  }
  {
    name = "the factor of yubico names no module of the stack";
    outcome = client_factor ? module;
    expectation = false;
  }
  {
    name = "yubico hands the hierarchy the package yubico-pam";
    outcome = map package_name hierarchy.programs;
    expectation = [ "yubico-pam" ];
  }
]
