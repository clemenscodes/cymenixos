{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    filter
    head
    match
    parseDrvName
    removeAttrs
    ;
  inherit (cymenixos) filling type;
  methods = cymenixos.tree.nodes."flavors/security/authentication/methods";
  inherit (methods.adapters) yubico;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = yubico.settings;
        inherit value;
      }
    );
  fill =
    value:
    filling {
      type = yubico.settings;
      inherit value;
    };
  filled = fill { };
  yielded =
    settings:
    yubico.implementation {
      node = {
        services = [ "login" ];
        position = 2;
      };
      settings = fill settings;
      contributions = [ ];
    };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  value_for =
    settings: key:
    (head (filter (receiving key) (yielded settings).contributions)).value;
  stack_key = "flavors.(flavor).security.authentication.stack";
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  stack_factor = settings: head (value_for settings stack_key).factors;
  client = {
    identifier = "16";
    registrations = [
      {
        account = "alice";
        identifiers = [
          "ccccccabcdef"
          "ccccccghijkl"
        ];
      }
    ];
    servers = [ "https://verification.example/wsapi/2.0/verify" ];
  };
  client_settings = {
    mode = "client";
    inherit client;
  };
  client_factor = stack_factor client_settings;
  response_factor = stack_factor { mode = "challenge_response"; };
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  package_name = package: (parseDrvName (store_name "${package}")).name;
  hierarchy = value_for { } hierarchy_key;
  client_hierarchy = value_for client_settings hierarchy_key;
in
[
  {
    name = "a yubico method works as a client by default, as pam_yubico does";
    outcome = filled.mode;
    expectation = "client";
  }
  {
    name = "a yubico method names no client by default";
    outcome = filled.client;
    expectation = null;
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
    name = "a client without the identifier of its client of the service misses a field";
    outcome = errors {
      client = removeAttrs client [ "identifier" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "yubico contributes to the stack and the hierarchy";
    outcome = map receiver_key (yielded { }).contributions;
    expectation = [
      stack_key
      hierarchy_key
    ];
  }
  {
    name = "the factor of a client of yubico names its client, its servers and its file of keys";
    outcome = {
      inherit (client_factor) kind kinds;
    };
    expectation = {
      kind = "yubico_otp";
      kinds.yubico_otp = {
        mode = "client";
        client = {
          identifier = "16";
          inherit (client) servers;
          key_file = "/etc/yubikey_mappings";
        };
      };
    };
  }
  {
    name = "the factor of yubico names pam_yubico of its package as its module";
    outcome = baseNameOf (stack_factor client_settings).module;
    expectation = "pam_yubico.so";
  }
  {
    name = "a client of yubico that names no client is an error at its client";
    outcome = map (stated_error: {
      inherit (stated_error) variant path;
    }) (yielded { }).errors;
    expectation = [
      {
        variant = "variant_field_absence";
        path = [ "client" ];
      }
    ];
  }
  {
    name = "a challenge response of yubico that names a client is an error at it";
    outcome =
      map (stated_error: stated_error.variant)
        (yielded {
          mode = "challenge_response";
          inherit client;
        }).errors;
    expectation = [ "variant_field_excess" ];
  }
  {
    name = "a client of yubico with its client is no error";
    outcome = (yielded client_settings).errors;
    expectation = [ ];
  }
  {
    name = "a client places the identifiers of the keys of every account in its file";
    outcome = map (file: file.path) client_hierarchy.configuration_files;
    expectation = [ "/etc/yubikey_mappings" ];
  }
  {
    name = "a challenge response places no file of keys";
    outcome =
      (value_for { mode = "challenge_response"; } hierarchy_key).configuration_files;
    expectation = [ ];
  }
  {
    name = "the factor of a challenge response of yubico states its mode and no client";
    outcome = response_factor.kinds.yubico_otp;
    expectation = {
      mode = "challenge_response";
      client = null;
    };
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
    name = "yubico hands the hierarchy the package yubico-pam";
    outcome = map package_name hierarchy.programs;
    expectation = [ "yubico-pam" ];
  }
]
