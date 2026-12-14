{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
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
      node.purposes = [ "elevation" ];
      settings = fill settings;
    };
  value_for =
    settings: channel: head (yielded settings).interface.realization.${channel};
  stack_channel = "authentication";
  root_channel = "root";
  stack_factor = settings: head (value_for settings stack_channel).factors;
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
  root_work = value_for { } root_channel;
  client_root_work = value_for client_settings root_channel;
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
    name = "yubico offers its realization in the channels authentication and root";
    outcome = attrNames (yielded { }).interface.realization;
    expectation = [
      stack_channel
      root_channel
    ];
  }
  {
    name = "the module of a client of yubico names its client, its file of keys and its servers";
    outcome = client_factor.modules.pam.arguments;
    expectation = [
      "mode=client"
      "id=16"
      "authfile=/etc/yubikey_mappings"
      "urllist=https://verification.example/wsapi/2.0/verify"
    ];
  }
  {
    name = "a client of yubico that names no servers leaves those of yubico";
    outcome =
      (stack_factor {
        mode = "client";
        client = client // {
          servers = [ ];
        };
      }).modules.pam.arguments;
    expectation = [
      "mode=client"
      "id=16"
      "authfile=/etc/yubikey_mappings"
    ];
  }
  {
    name = "the factor of yubico offers pam_yubico of its package as its module of pam";
    outcome = baseNameOf client_factor.modules.pam.path;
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
    outcome = map (file: file.path) client_root_work.configuration_files;
    expectation = [ "/etc/yubikey_mappings" ];
  }
  {
    name = "a challenge response places no file of keys";
    outcome =
      (value_for { mode = "challenge_response"; } root_channel).configuration_files;
    expectation = [ ];
  }
  {
    name = "the module of a challenge response of yubico states its mode and no client";
    outcome = response_factor.modules.pam.arguments;
    expectation = [ "mode=challenge-response" ];
  }
  {
    name = "the factor of yubico takes the purposes of its node";
    outcome = client_factor.purposes;
    expectation = [ "elevation" ];
  }
  {
    name = "yubico offers the root the package yubico-pam";
    outcome = map package_name root_work.programs;
    expectation = [ "yubico-pam" ];
  }
]
